// The Appearance picker in the footer: match the system, light, or dark. The style sheets only know prefers-color-scheme,
// so a forced choice switches those rules on or off instead of keeping a second copy of every colour.
// Loaded in the head, after the style sheets, so a saved choice is in place before the first paint.
(function () {
  var KEY = 'duke.appearance', dark = matchMedia('(prefers-color-scheme: dark)'), rules = [];
  function saved() { try { return localStorage.getItem(KEY) || 'system'; } catch (e) { return 'system'; } }
  [].slice.call(document.styleSheets).forEach(function (sheet) {
    try {
      [].slice.call(sheet.cssRules).forEach(function (r) {
        if (r.media && /prefers-color-scheme:\s*dark/.test(r.media.mediaText)) rules.push([r, r.media.mediaText]);
      });
    } catch (e) { /* a sheet from another site cannot be read */ }
  });
  function apply(choice) {
    var isDark = choice === 'dark' || (choice === 'system' && dark.matches);
    rules.forEach(function (r) { r[0].media.mediaText = choice === 'system' ? r[1] : isDark ? 'all' : 'not all'; });
    document.documentElement.style.colorScheme = choice === 'system' ? 'light dark' : choice;
    [].slice.call(document.querySelectorAll('meta[name="theme-color"]')).forEach(function (m) { m.content = isDark ? '#000000' : '#fdfdfd'; });
    dispatchEvent(new Event('themechange')); // the footer band is a canvas, so it has to redraw
  }
  apply(saved());
  dark.addEventListener('change', function () { apply(saved()); });
  document.addEventListener('DOMContentLoaded', function () {
    var pick = document.getElementById('themePicker');
    if (!pick) return;
    pick.value = saved();
    pick.addEventListener('change', function () {
      try { localStorage.setItem(KEY, pick.value); } catch (e) { /* private window: the choice lasts for this visit */ }
      apply(pick.value);
    });
  });
})();
