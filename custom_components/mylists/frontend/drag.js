const HOLD_MS = 650;
const SCROLL_SLOP = 8;
const MOUSE_DRAG_SLOP = 5;
const EDGE = 56;

function scrollContainer(element, horizontal) {
  const overflow = horizontal ? "overflowX" : "overflowY";
  const extent = horizontal ? "scrollWidth" : "scrollHeight";
  const viewport = horizontal ? "clientWidth" : "clientHeight";
  for (let node = element; node; node = node.parentElement || node.getRootNode().host) {
    if (/^(auto|scroll|overlay)$/.test(getComputedStyle(node)[overflow]) &&
        node[extent] > node[viewport]) return node;
  }
  return document.scrollingElement;
}

export class ListDrag {
  constructor(drop) {
    this.drop = drop;
  }

  bind(row, group, id, horizontal = false) {
    row.dataset.reorderId = id;
    const surface = target => !target.closest("input, button.icon");
    row.addEventListener("contextmenu", event => {
      const touch = event.pointerType === "touch" ||
        (this.gesture?.row === row && this.gesture.touchId !== undefined);
      if (touch && surface(event.target)) event.preventDefault();
    });
    row.addEventListener("mousedown", event => {
      if (event.button !== 0 || event.ctrlKey || !surface(event.target)) return;
      this.begin(row, group, horizontal, event);
    });
    row.addEventListener("touchstart", event => {
      if (!surface(event.target) || event.touches.length !== 1) return;
      const touch = event.changedTouches[0];
      this.begin(row, group, horizontal, touch, touch.identifier);
      this.gesture.hold = setTimeout(() => this.activate(), HOLD_MS);
    }, {passive: true});
  }

  begin(row, group, horizontal, point, touchId) {
    this.cancel();
    const controller = new AbortController();
    const gesture = this.gesture = {
      row, group, horizontal, touchId, controller,
      x: point.clientX, y: point.clientY,
      startX: point.clientX, startY: point.clientY,
    };
    const listen = (target, event, callback, options = {}) =>
      target.addEventListener(event, callback, {...options, signal: controller.signal});

    listen(window, "blur", () => this.cancel());
    listen(document, "visibilitychange", () => {
      if (document.hidden) this.cancel();
    });
    listen(window, "keydown", event => {
      if (event.key === "Escape") {
        event.preventDefault();
        this.cancel();
      }
    });

    if (touchId === undefined) {
      listen(window, "mousemove", event => {
        if (!(event.buttons & 1)) {
          this.cancel();
          return;
        }
        if (!gesture.active &&
            Math.hypot(event.clientX - gesture.startX, event.clientY - gesture.startY) < MOUSE_DRAG_SLOP) return;
        if (!gesture.active) {
          this.activate();
          if (!gesture.active) return;
          this.preventDragClick();
        }
        event.preventDefault();
        this.position(event);
      });
      listen(window, "mouseup", event => {
        if (event.button === 0) this.finish(event);
      });
      return;
    }

    const findTouch = event => Array.from(event.changedTouches).find(t => t.identifier === touchId);
    listen(window, "touchstart", event => {
      if (event.touches.length > 1) this.cancel();
    }, {passive: true});
    listen(window, "touchmove", event => {
      const touch = findTouch(event);
      if (!touch) return;
      if (!gesture.active) {
        if (Math.hypot(touch.clientX - gesture.startX, touch.clientY - gesture.startY) > SCROLL_SLOP ||
            !event.cancelable) this.cancel();
        return;
      }
      if (!event.cancelable) {
        this.cancel();
        return;
      }
      event.preventDefault();
      this.position(touch);
    }, {passive: false});
    listen(window, "touchend", event => {
      const touch = findTouch(event);
      if (!touch) return;
      if (gesture.active && event.cancelable) event.preventDefault();
      this.finish(touch);
    }, {passive: false});
    listen(window, "touchcancel", event => {
      if (findTouch(event)) this.cancel();
    });
  }

  preventDragClick() {
    // Browsers may still emit a click after a drag or after cancelling with Escape.
    // A new press or tap belongs to an independent gesture.
    const controller = new AbortController();
    const options = {capture: true, signal: controller.signal};
    const clear = () => controller.abort();
    window.addEventListener("mousedown", clear, options);
    window.addEventListener("touchstart", clear, {...options, passive: true});
    window.addEventListener("click", event => {
      if (event.button !== 0 || event.detail === 0) return;
      event.preventDefault();
      event.stopImmediatePropagation();
      clear();
    }, options);
  }

  activate() {
    const g = this.gesture;
    if (!g?.row.isConnected) {
      this.cancel();
      return;
    }
    const start = g.horizontal ? "left" : "top";
    const size = g.horizontal ? "width" : "height";
    g.axis = g.horizontal ? "X" : "Y";
    g.start = start;
    g.rows = Array.from(g.group.children).filter(row => row.dataset.reorderId);
    g.index = g.rows.indexOf(g.row);
    g.rects = g.rows.map(row => row.getBoundingClientRect());
    if (g.rows.length < 2) {
      this.cancel();
      return;
    }

    g.scroller = scrollContainer(g.group, g.horizontal);
    g.reference = g.group.getBoundingClientRect()[start];
    g.scrollKey = g.horizontal ? "scrollLeft" : "scrollTop";
    g.groupScroll = g.group[g.scrollKey];
    g.thresholds = g.rects.map(rect => rect[start] + rect[size] / 2);
    const row = g.rects[g.index];
    const gap = g.index + 1 < g.rows.length
      ? g.rects[g.index + 1][start] - row[start] - row[size]
      : row[start] - g.rects[g.index - 1][start] - g.rects[g.index - 1][size];
    g.step = row[size] + gap;
    g.active = true;
    g.group.classList.add("reordering");
    g.row.classList.add("dragged");
    const animate = () => {
      this.scroll(g);
      this.layout(g);
      g.frame = requestAnimationFrame(animate);
    };
    g.frame = requestAnimationFrame(animate);
  }

  position(point) {
    this.gesture.x = point.clientX;
    this.gesture.y = point.clientY;
  }

  scroll(g) {
    const coordinate = g.horizontal ? g.x : g.y;
    const viewport = g.horizontal ? window.innerWidth : window.innerHeight;
    const rect = g.scroller === document.scrollingElement ? null : g.scroller.getBoundingClientRect();
    const min = Math.max(0, rect?.[g.start] ?? 0);
    const max = Math.min(viewport, rect?.[g.horizontal ? "right" : "bottom"] ?? viewport);
    const edge = Math.min(EDGE, (max - min) / 3);
    if (edge <= 0) return;
    const amount = coordinate < min + edge ? coordinate - min - edge
      : coordinate > max - edge ? coordinate - max + edge : 0;
    if (amount) g.scroller[g.scrollKey] += Math.sign(amount) * Math.min(24, Math.ceil(Math.abs(amount) / 3));
  }

  layout(g) {
    const coordinate = g.horizontal ? g.x : g.y;
    const initial = g.horizontal ? g.startX : g.startY;
    const drift = g.group.getBoundingClientRect()[g.start] - g.reference -
      (g.group[g.scrollKey] - g.groupScroll);
    const offset = coordinate - initial - drift;
    const center = g.thresholds[g.index] + offset;
    let target = g.index;
    if (center < g.thresholds[g.index]) {
      while (target > 0 && center < g.thresholds[target - 1]) target--;
    } else {
      while (target < g.rows.length - 1 && center > g.thresholds[target + 1]) target++;
    }
    g.target = target;
    for (const [index, row] of g.rows.entries()) {
      const shift = index === g.index ? offset
        : index > g.index && index <= target ? -g.step
        : index < g.index && index >= target ? g.step : 0;
      row.style.transform = shift ? `translate${g.axis}(${shift}px)` : "";
    }
  }

  finish(point) {
    const g = this.gesture;
    if (!g?.active) {
      this.cancel();
      return;
    }
    this.position(point);
    this.layout(g);
    const target = g.rows[g.target].dataset.reorderId;
    this.cancel();
    if (g.target !== g.index) this.drop(g.row, target, g.target > g.index);
  }

  cancel() {
    const g = this.gesture;
    if (!g) return;
    this.gesture = null;
    g.controller.abort();
    clearTimeout(g.hold);
    if (!g.active) return;
    cancelAnimationFrame(g.frame);
    g.group.classList.remove("reordering");
    g.row.classList.remove("dragged");
    for (const row of g.rows) row.style.removeProperty("transform");
  }
}
