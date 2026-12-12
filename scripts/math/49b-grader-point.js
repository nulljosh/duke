// One draggable grid point, grader takes {x, y} ("Plot the new point" after a
// dilation): ask the grader which grid point it accepts, then drag there.
// ponytail: integer points only, within the point's constraints or -10..10.
window.__duo.solveGraderPoint = async function () {
  const pts = this.gridPoints(); if (!pts || pts.length !== 1) return false;
  const b = this.curBlob(), grade = this.grader(); if (!b || !grade) return false;
  const d = this.diagram(); let out = {}; try { out = d.f.contentWindow.getOutputVariables() || {}; } catch (e) {}
  const key = Object.keys(out)[0] || (String(b.grading_function).match(/input\.(\w+)/) || [])[1]; if (!key) return false;
  const p = pts[0], c = (p.options && p.options.constraints) || {};
  const lo = v => isFinite(v) ? Math.ceil(v) : -10, hi = v => isFinite(v) ? Math.floor(v) : 10;
  for (let x = lo(c.xMin); x <= hi(c.xMax); x++) for (let y = lo(c.yMin); y <= hi(c.yMax); y++) {
    let r; try { r = grade({ [key]: { x, y } }); } catch (e) { continue; }
    if (!this.gOk(r)) continue;
    if (Math.abs(p.x - x) > 1e-9 || Math.abs(p.y - y) > 1e-9) await this.dragPointTo(p, x, y);
    const q = this.gridPoints()[0]; return Math.abs(q.x - x) < 1e-9 && Math.abs(q.y - y) < 1e-9;
  }
  return false;
};
;'__duo ready';
