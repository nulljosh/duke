// Footer band, after Hermes: the brand grid and every game's glyph in a row, cut like a line
// engraving in plain 2D canvas. Faint rules run across the band; inside the glyphs they thicken, and thicken again on
// the edge facing away from the light, so the glyphs look cut into the page. The row slides past slowly and loops: the strip is
// drawn once per size and theme, and CSS moves it (landing.css, band-slide), so nothing is redrawn while it runs.
(function () {
  var band = document.querySelector('.word-band'), canvas = band && band.querySelector('canvas');
  if (!canvas) return;

  // Each glyph is drawn white on a 100 unit square: the brand grid first, then every game's card glyph (the same
  // drawing as its tile above), so the footer names every game Duke plays.
  var GLYPHS = [
    function (c) { // the mark: three tiles and play, as in the icon
      [[14, 14], [54, 14], [14, 54]].forEach(function (p) { c.beginPath(); c.roundRect(p[0], p[1], 32, 32, 8); c.fill(); });
      c.beginPath(); c.moveTo(60, 58); c.lineTo(60, 82); c.lineTo(80, 70); c.closePath(); c.fill();
    }
  ];
  var pending = 0;
  [].slice.call(document.querySelectorAll('#games .g-tile svg')).forEach(function (svg) {
    var img = new Image(); pending++;
    img.onload = function () { if (--pending === 0) draw(); };
    img.src = 'data:image/svg+xml,' + encodeURIComponent(new XMLSerializer().serializeToString(svg).replace(/stroke-width="4"/g, 'stroke-width="5"'));
    GLYPHS.push(function (c) { if (img.complete && img.naturalWidth) c.drawImage(img, 0, 0, 100, 100); });
  });
  // One row of glyphs, evenly spaced. `step` is whole pixels so one full set lands on a pixel and the loop has no seam.
  function grid(h) {
    var cell = h * 0.8, step = Math.round(cell * 1.2);
    return { cell: cell, step: step, set: step * GLYPHS.length };
  }
  function paint(c, w, h, colour) {
    var g = grid(h);
    for (var i = 0; i * g.step < w; i++) {
      c.save(); c.translate(i * g.step + (g.step - g.cell) / 2, (h - g.cell) / 2); c.scale(g.cell / 100, g.cell / 100);
      c.fillStyle = c.strokeStyle = colour; GLYPHS[i % GLYPHS.length](c); c.restore();
    }
  }

  var ctx = canvas.getContext('2d');
  if (!ctx) return;
  function layer(w, h) { var c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
  // Horizontal rules `t` px thick, one every `pitch` px, kept only where `mask` is drawn (everywhere when null).
  function rules(w, h, pitch, t, colour, mask) {
    var c = layer(w, h), x = c.getContext('2d');
    x.fillStyle = colour;
    for (var y = 0; y < h; y += pitch) x.fillRect(0, Math.round(y + (pitch - t) / 2), w, Math.max(1, Math.round(t)));
    if (mask) { x.globalCompositeOperation = 'destination-in'; x.drawImage(mask, 0, 0); }
    return c;
  }
  var drawnW = 0;
  function draw() {
    var dpr = Math.min(window.devicePixelRatio || 1, 2), view = Math.round(band.clientWidth * dpr), h = Math.round(band.clientHeight * dpr);
    if (!view || !h) return;
    var set = grid(h).set, w = view + set;
    drawnW = view; canvas.width = w; canvas.height = h;
    canvas.style.width = w / dpr + 'px';
    band.style.setProperty('--band-set', -set / dpr + 'px');
    var colour = getComputedStyle(band).color, pitch = Math.min(5 * dpr, Math.max(3 * dpr, grid(h).cell / 22)), s = Math.max(2, h * 0.014);
    var glyphs = layer(w, h); paint(glyphs.getContext('2d'), w, h, '#fff');
    // the shadow side: glyph pixels whose neighbour down and right is outside the glyph (light from the top left)
    var shade = layer(w, h), sc = shade.getContext('2d');
    sc.drawImage(glyphs, 0, 0); sc.globalCompositeOperation = 'destination-out'; sc.drawImage(glyphs, -s, -s);
    ctx.globalAlpha = 0.28; ctx.drawImage(rules(w, h, pitch, dpr * 0.75, colour, null), 0, 0);
    ctx.globalAlpha = 1; ctx.drawImage(rules(w, h, pitch, pitch * 0.32, colour, glyphs), 0, 0);
    ctx.drawImage(rules(w, h, pitch, pitch * 0.6, colour, shade), 0, 0);
    // each glyph's column in its own colour: the mark in Duke orange, then every game in its card's colour
    var cs = getComputedStyle(document.documentElement), step = grid(h).step, cols = ['--accent'].concat([].slice.call(document.querySelectorAll('#games .games li')).map(function (li) {
      return li.style.getPropertyValue('--game').replace(/var\((.*)\)/, '$1').replace('--g-', '--l-').trim();
    }));
    ctx.globalCompositeOperation = 'source-atop';
    for (var i = 0; i * step < w; i++) { ctx.fillStyle = cs.getPropertyValue(cols[i % cols.length]).trim() || colour; ctx.fillRect(i * step, 0, step, h); }
    ctx.globalCompositeOperation = 'source-over';
    // fade out toward the legal line
    var g = ctx.createLinearGradient(0, h * 0.88, 0, h);
    g.addColorStop(0, '#000'); g.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.globalCompositeOperation = 'destination-in'; ctx.fillStyle = g; ctx.fillRect(0, 0, w, h);
    ctx.globalCompositeOperation = 'source-over';
  }
  band.classList.add('live');
  draw();
  // iOS fires resize as the toolbar slides; only a width change needs a redraw
  window.addEventListener('resize', function () { if (Math.round(band.clientWidth * Math.min(window.devicePixelRatio || 1, 2)) !== drawnW) draw(); });
  window.addEventListener('themechange', draw); // theme.js: the system changed, or the Appearance picker did
})();
