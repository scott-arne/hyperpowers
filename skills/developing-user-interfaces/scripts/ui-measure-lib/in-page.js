/*
 * In-page measurement code for ui-measure.
 *
 * A plain browser script with no module syntax: the ui-measure command runs
 * it with page.evaluate inside a function whose globalThis is a fresh object
 * the page cannot reach, and the tests inline it. It assigns globalThis.uiMeasure.measure,
 * which reads the rendered layout at the current viewport and returns one
 * entry per check, and globalThis.uiMeasure.onScreen, which says whether
 * elements lie inside the clipping check's bounds. The caller waits for
 * `load` and `document.fonts.ready` first. Geometry is
 * getBoundingClientRect, so it is relative to the viewport at the current
 * scroll position. The contrast check scrolls to hit-test text outside the
 * viewport and restores the position before measure() returns.
 *
 * Everything lives inside one function scope and only uiMeasure is
 * published: the tests' inline copy runs in the application's own global
 * scope, where a top-level declaration would collide with a page `const` or `let` of the
 * same name (a SyntaxError that stops injection) or silently replace a page
 * function, changing the page under measurement. New checks belong inside
 * it too, where they share isVisible, selectorFor and inScope.
 */

(function () {
  function round2(n) {
    return Math.round(n * 100) / 100;
  }

  function clipsOverflow(value) {
    return value === 'hidden' || value === 'clip';
  }

  function scrollsOverflow(value) {
    return value === 'auto' || value === 'scroll';
  }

  function isPositioned(cs) {
    return cs.position === 'absolute' || cs.position === 'fixed';
  }

  function isInlineLevel(cs) {
    return cs.display.startsWith('inline');
  }

  function lineClamp(cs) {
    return parseInt(cs.getPropertyValue('-webkit-line-clamp'), 10) || 0;
  }

  // An ellipsis is drawn only where overflow-x clips, and a line clamp hides
  // lines only where overflow-y does; otherwise the text overflows visibly and
  // the declaration truncates nothing.
  function truncatesX(cs) {
    return cs.textOverflow !== 'clip' && clipsOverflow(cs.overflowX);
  }

  function truncatesY(cs) {
    return lineClamp(cs) > 0 && clipsOverflow(cs.overflowY);
  }

  /*
   * True when `clip`, `clip-path: inset()` or a 1 px overflow-clipping box
   * leaves at most 1 px of the node showing. This is how visually hidden
   * (.sr-only) content is written; other clip-path shapes are not parsed.
   */
  function clippedToSliver(node, cs) {
    const r = node.getBoundingClientRect();
    if (isPositioned(cs) && cs.clip.startsWith('rect(')) {
      const parts = cs.clip.slice(5, -1).split(/[\s,]+/).filter(Boolean);
      const at = (s, auto) => (s === 'auto' ? auto : parseFloat(s));
      const top = at(parts[0], 0);
      const right = at(parts[1], r.width);
      const bottom = at(parts[2], r.height);
      const left = at(parts[3], 0);
      if (right - left <= 1 || bottom - top <= 1) return true;
    }
    const inset = /^inset\(([^)]*)\)/.exec(cs.clipPath);
    if (inset) {
      const [t, rt = t, b = t, l = rt] = inset[1].split(/\s+round\s+/)[0].trim().split(/\s+/);
      const len = (s, ref) => (s.endsWith('%') ? (parseFloat(s) / 100) * ref : parseFloat(s));
      if (r.width - len(l, r.width) - len(rt, r.width) <= 1) return true;
      if (r.height - len(t, r.height) - len(b, r.height) <= 1) return true;
    }
    if (clipsOverflow(cs.overflowX) && r.width <= 1) return true;
    if (clipsOverflow(cs.overflowY) && r.height <= 1) return true;
    return false;
  }

  /*
   * Visible: a non-zero box, computed visibility `visible`, and neither the
   * element nor an ancestor has `display: none`, zero opacity, or a clip that
   * leaves 1 px or less.
   */
  function isVisible(el) {
    const rect = el.getBoundingClientRect();
    if (rect.width <= 0 || rect.height <= 0) return false;
    if (getComputedStyle(el).visibility !== 'visible') return false;
    for (let node = el; node && node !== document.documentElement; node = node.parentElement) {
      const cs = getComputedStyle(node);
      if (cs.display === 'none' || parseFloat(cs.opacity) <= 0) return false;
      if (clippedToSliver(node, cs)) return false;
    }
    return true;
  }

  function idIsUnique(id, root = document) {
    return root.querySelectorAll('#' + CSS.escape(id)).length === 1;
  }

  function selectorStep(el) {
    let step = el.localName;
    for (const c of el.classList) step += '.' + CSS.escape(c);
    let n = 1;
    for (let sib = el.previousElementSibling; sib; sib = sib.previousElementSibling) {
      if (sib.localName === el.localName) n++;
    }
    return `${step}:nth-of-type(${n})`;
  }

  /*
   * `#id` when the id is unique in `root`; otherwise the path of
   * `tag.class:nth-of-type(n)` steps from the nearest ancestor with a unique
   * id, or from `body`, so twin elements get distinct selectors. In a shadow
   * root the path starts at the root's top-level element, since a selector
   * queried from a shadow root cannot reach the document's `body`.
   */
  function selectorFor(el, root = document) {
    const steps = [];
    for (let node = el; node; node = node.parentElement) {
      if (node.id && idIsUnique(node.id, root)) {
        steps.unshift('#' + CSS.escape(node.id));
        break;
      }
      if (node === document.body || node === document.documentElement) {
        steps.unshift(node.localName);
        break;
      }
      steps.unshift(selectorStep(node));
    }
    return steps.join(' > ');
  }

  function inScope(el, scope) {
    return !scope || el.closest(scope) !== null;
  }

  function formsContainingBlock(cs) {
    return cs.transform !== 'none' || cs.perspective !== 'none' || cs.filter !== 'none' ||
      /paint|layout|strict|content/.test(cs.contain) || /transform|perspective|filter/.test(cs.willChange);
  }

  function bodyOverflowPropagates() {
    const cs = getComputedStyle(document.documentElement);
    return cs.overflowX === 'visible' && cs.overflowY === 'visible';
  }

  /*
   * The ancestors whose overflow can cut `el`: its containing-block chain.
   * An overflow-hidden ancestor between an absolutely positioned element and
   * its positioned containing block does not clip it, and nothing but a
   * transformed ancestor clips a fixed element, so those are skipped. The root
   * is left out (it is the viewport), and so is `body` when its overflow
   * propagates to the viewport. `fixed` says whether the chain runs through a
   * fixed element, which places `el` relative to the viewport.
   */
  function containingChain(el) {
    const root = document.documentElement;
    const bodyPropagates = bodyOverflowPropagates();
    let position = getComputedStyle(el).position;
    let fixed = position === 'fixed';
    const chain = [];
    for (let node = el.parentElement; node && node !== root; node = node.parentElement) {
      const cs = getComputedStyle(node);
      const holds = position === 'absolute' ? cs.position !== 'static' || formsContainingBlock(cs)
        : position === 'fixed' ? formsContainingBlock(cs)
          : true;
      if (!holds) continue;
      if (!(node === document.body && bodyPropagates) && cs.display !== 'inline' && cs.display !== 'contents') {
        chain.push({ node, cs });
      }
      position = cs.position;
      if (position === 'fixed') fixed = true;
    }
    return { chain, fixed };
  }

  function paddingBox(anc) {
    const ar = anc.getBoundingClientRect();
    const box = { left: ar.left + anc.clientLeft, top: ar.top + anc.clientTop };
    box.right = box.left + anc.clientWidth;
    box.bottom = box.top + anc.clientHeight;
    return box;
  }

  // How far `rect` extends past the padding box of `anc` on the axes `anc`
  // does not let overflow show, per `keep(overflowValue)`.
  function overhang(rect, anc, cs, keep) {
    return sidesPast(rect, paddingBox(anc), keep(cs.overflowX), keep(cs.overflowY));
  }

  /*
   * The vertical extent of the clipping bound, in viewport coordinates at the
   * current scroll position. A fixed chain sits on the viewport, and so does
   * everything on a page whose viewport does not scroll vertically. Otherwise
   * the bound is the document, from its top to the end of the in-flow content
   * (see flowEnd), and never shorter than the viewport: scrollHeight is not
   * used because positioned content adds to it, so a dropdown running past
   * the end of a short page would lengthen the bound and pass.
   */
  function verticalBounds(fixed, pageFlowEnd) {
    const root = document.documentElement;
    const viewportSource = bodyOverflowPropagates() ? document.body : root;
    if (fixed || clipsOverflow(getComputedStyle(viewportSource).overflowY)) {
      return { top: 0, bottom: root.clientHeight };
    }
    return { top: -window.scrollY, bottom: Math.max(root.clientHeight - window.scrollY, pageFlowEnd) };
  }

  /*
   * The lowest bottom edge of the in-flow content among `visible`, which must
   * be the page's whole visible list, never a scoped one: the page's length
   * does not depend on what is being measured. -Infinity when nothing is in
   * flow. Content inside a box below `body` that clips or scrolls its
   * overflow is left out (the box itself counts): a tall inner scroller's
   * content does not lengthen the page. `body`'s own overflow counts as such
   * a box only when it does not propagate to the viewport (the root has its
   * own overflow set) and its overflow-y is not visible: then `body` clips or scrolls its
   * content vertically, so the content is left out and `body`'s own box counts
   * instead. Only the vertical axis matters for the page's end.
   */
  function flowEnd(visible) {
    const body = document.body;
    const bodyCs = getComputedStyle(body);
    const bodyClips = !bodyOverflowPropagates() && bodyCs.overflowY !== 'visible';
    let end = bodyClips ? body.getBoundingClientRect().bottom : -Infinity;
    for (const el of visible) {
      let inFlow = true;
      for (let node = el; node && node !== document.documentElement; node = node.parentElement) {
        const cs = getComputedStyle(node);
        if (isPositioned(cs) ||
          (node !== el && (node !== body || bodyClips) && (cs.overflowX !== 'visible' || cs.overflowY !== 'visible'))) {
          inFlow = false;
          break;
        }
      }
      if (inFlow) end = Math.max(end, el.getBoundingClientRect().bottom);
    }
    return end;
  }

  function sidesPast(rect, box, horizontal, vertical) {
    // Within 1 px counts as inside, so subpixel rounding is never reported.
    const tol = 1;
    const over = {};
    if (horizontal) {
      if (box.left - rect.left > tol) over.left = round2(box.left - rect.left);
      if (rect.right - box.right > tol) over.right = round2(rect.right - box.right);
    }
    if (vertical) {
      if (box.top - rect.top > tol) over.top = round2(box.top - rect.top);
      if (rect.bottom - box.bottom > tol) over.bottom = round2(rect.bottom - box.bottom);
    }
    return Object.keys(over).length ? over : null;
  }

  /*
   * What of `el` a cut would hide: the union of its text boxes when its
   * children are only text, otherwise its content box (the border box less
   * border and padding). Padding, border and background are left out because
   * a full-bleed banner pulled past an overflow-hidden card by negative
   * margins loses only that, and nothing a reader needs. Text running past
   * `el`'s own box is kept to the part `el` itself lets show; cutting the
   * rest is the truncation check's concern.
   */
  function contentRect(el) {
    const cs = getComputedStyle(el);
    const r = el.getBoundingClientRect();
    if (onlyText(el)) {
      const rects = ownTextRects(el).filter(t => t.width > 0 || t.height > 0);
      if (rects.length) {
        const own = paddingBox(el);
        const keepX = cs.overflowX !== 'visible';
        const keepY = cs.overflowY !== 'visible';
        return {
          left: Math.max(Math.min(...rects.map(t => t.left)), keepX ? own.left : -Infinity),
          right: Math.min(Math.max(...rects.map(t => t.right)), keepX ? own.right : Infinity),
          top: Math.max(Math.min(...rects.map(t => t.top)), keepY ? own.top : -Infinity),
          bottom: Math.min(Math.max(...rects.map(t => t.bottom)), keepY ? own.bottom : Infinity)
        };
      }
    }
    const px = name => parseFloat(cs[name]) || 0;
    return {
      left: r.left + px('borderLeftWidth') + px('paddingLeft'),
      right: r.right - px('borderRightWidth') - px('paddingRight'),
      top: r.top + px('borderTopWidth') + px('paddingTop'),
      bottom: r.bottom - px('borderBottomWidth') - px('paddingBottom')
    };
  }

  /*
   * The first chain ancestor that cuts `el`, walking outward, and the axes
   * still open past the chain (to the viewport). An axis closes at the first
   * ancestor that owns what overflows on it: a scroller, whose content is
   * reached by scrolling it, or, for inline-level content, an ellipsis or
   * line-clamp box that is active (see truncatesX), whose cut the truncation
   * check judges. Ancestors past that point never see the content, so they
   * cannot cut it; the owning box is itself measured as an element against
   * them.
   */
  function cutBy(el, chain) {
    const rect = contentRect(el);
    const inline = isInlineLevel(getComputedStyle(el));
    let openX = true;
    let openY = true;
    for (const { node, cs } of chain) {
      const ownsX = scrollsOverflow(cs.overflowX) || (inline && truncatesX(cs));
      const ownsY = scrollsOverflow(cs.overflowY) || (inline && truncatesY(cs));
      const over = sidesPast(rect, paddingBox(node),
        openX && !ownsX && clipsOverflow(cs.overflowX), openY && !ownsY && clipsOverflow(cs.overflowY));
      if (over) return { cut: { ancestor: node, over }, openX, openY };
      if (ownsX) openX = false;
      if (ownsY) openY = false;
    }
    return { cut: null, openX, openY };
  }

  /*
   * The edges `rect` lies wholly past, within sidesPast's 1 px tolerance, on
   * the axes being checked, each with the gap from that edge to the rect's
   * nearest side; null when no checked edge has the whole rect beyond it. A
   * rect past two edges (above and left) yields both, because the gaps are
   * judged against different viewport dimensions and either can show the
   * element is parked far away.
   */
  function whollyPast(rect, box, horizontal, vertical) {
    const tol = 1;
    const sides = [];
    if (horizontal) {
      if (rect.right - box.left <= tol) sides.push({ side: 'left', gap: Math.max(0, box.left - rect.right) });
      if (box.right - rect.left <= tol) sides.push({ side: 'right', gap: Math.max(0, rect.left - box.right) });
    }
    if (vertical) {
      if (rect.bottom - box.top <= tol) sides.push({ side: 'top', gap: Math.max(0, box.top - rect.bottom) });
      if (box.bottom - rect.top <= tol) sides.push({ side: 'bottom', gap: Math.max(0, rect.top - box.bottom) });
    }
    return sides.length ? sides : null;
  }

  function isFocusable(el) {
    return el.tabIndex >= 0 && !el.matches(':disabled') && el.closest('[inert]') === null;
  }

  // What keyboard focus would land on to bring `el` into view: `el` itself,
  // or its first focusable descendant in flat-tree preorder, which searches
  // an element's open shadow root before its light children. isFocusable's
  // closest('[inert]') stops at a shadow root, so an inert element's subtree
  // is skipped here instead.
  function focusTargetOf(el) {
    if (isFocusable(el)) return el;
    if (el.hasAttribute('inert')) return null;
    for (const tree of [el.shadowRoot, el].filter(Boolean)) {
      for (const child of tree.children) {
        const target = focusTargetOf(child);
        if (target) return target;
      }
    }
    return null;
  }

  // The selector for `el`, or, inside shadow roots, a path: the outermost
  // host's selector in the document, then each later item unique within the
  // next shadow root, ending with `el`'s. The CLI walks it through CDP.
  // Null when an item queried from its shadow root finds another element:
  // a top-level step there has no anchor, so a nested twin earlier in tree
  // order can match it, and a wrong path would fail the whole probe.
  function targetPathFor(el) {
    const items = [];
    for (let node = el; ;) {
      const root = node.getRootNode();
      const item = selectorFor(node, root);
      if (root !== document && root.querySelector(item) !== node) return null;
      items.unshift(item);
      if (root === document) break;
      node = root.host;
    }
    return items.length === 1 ? items[0] : items;
  }

  function hasOwnText(el) {
    for (const child of el.childNodes) {
      if (child.nodeType === Node.TEXT_NODE && child.textContent.trim()) return true;
    }
    return false;
  }

  /*
   * Text laid out in `el`'s own lines: its text nodes, or those of inline-level
   * descendants. An ellipsis box often holds its label in a child (a link in a
   * table cell, a span in a component), and the box, not the child, is what
   * cuts it.
   */
  function hasLineText(el) {
    if (hasOwnText(el)) return true;
    for (const child of el.children) {
      const display = getComputedStyle(child).display;
      if ((display.startsWith('inline') || display === 'contents') && hasLineText(child)) return true;
    }
    return false;
  }

  function onlyText(el) {
    if (!el.firstChild) return false;
    for (const child of el.childNodes) {
      if (child.nodeType !== Node.TEXT_NODE && child.nodeType !== Node.COMMENT_NODE) return false;
    }
    return el.textContent.trim() !== '';
  }

  /*
   * Alignment candidates are visible leaf boxes. Inline boxes inside running
   * text are left out: words on consecutive lines overlap horizontally and
   * would pair as a misaligned column.
   */
  function isAlignmentCandidate(el) {
    const tag = el.localName;
    const leaf = tag === 'input' ? el.type !== 'hidden'
      : ['select', 'textarea', 'button', 'a', 'img', 'svg'].includes(tag) || onlyText(el);
    if (!leaf) return false;
    return !(getComputedStyle(el).display === 'inline' && el.parentElement && hasOwnText(el.parentElement));
  }

  const CONTROL_TAGS = ['input', 'select', 'textarea', 'button'];

  // The kind a candidate is paired by across wrappers: a control or button, an
  // image or icon, or a text-only element. Anything else (a link holding an
  // icon and a label) is paired only with its siblings.
  function alignmentKind(el) {
    if (CONTROL_TAGS.includes(el.localName)) return 'control';
    if (el.localName === 'img' || el.localName === 'svg') return 'image';
    return onlyText(el) ? 'text' : null;
  }

  function isFlexOrGrid(cs) {
    return /^(inline-)?(flex|grid)$/.test(cs.display);
  }

  /*
   * The candidate pairs to compare, as index pairs (i, j) with i < j in
   * document order: candidates sharing a parent, and candidates of one kind
   * whose nearest common ancestor is a flex or grid container. The second
   * group exists because form markup wraps each label and control in its own
   * element inside a flex row, so the controls a reader sees side by side are
   * cousins, not siblings. A candidate is filed under each flex or grid
   * ancestor together with the child of that ancestor it descends from; two
   * candidates filed under one container through different children have that
   * container as their nearest common ancestor, so no pair is found under two
   * containers. A pair sharing a parent is left to the parent group. A pair
   * through a container is kept only when both candidates have the same
   * pairing tag. Controls and images pair by kind: `input`, `select`,
   * `textarea` and `button` count as one tag, and so do `img` and `svg`. Text
   * pairs by its own tag. So form fields in a wrapped row pair, a button
   * beside inputs pairs, a logo beside an icon pairs, while a heading in one
   * card and a paragraph in another, which stacked cards put at unrelated
   * offsets, do not. The wrapper markup above a candidate is ignored, so
   * differently wrapped fields still pair. Each pair is handed to `visit` as
   * it is found, in group order, not sorted.
   *
   * Pairing stays quadratic in time: in one grid of text items, measured at
   * one width, 6000 items (18 million pairs) add about 2 s and 10000 items
   * about 5 s. No pair is stored, so memory grows with the findings, not
   * with the pairs.
   */
  function forEachAlignmentPair(candidates, visit) {
    const byParent = new Map();
    const byContainer = new Map();
    const layout = new Map();
    const flexOrGrid = node => {
      if (!layout.has(node)) layout.set(node, isFlexOrGrid(getComputedStyle(node)));
      return layout.get(node);
    };
    candidates.forEach((el, i) => {
      if (!byParent.has(el.parentElement)) byParent.set(el.parentElement, []);
      byParent.get(el.parentElement).push(i);
      const kind = alignmentKind(el);
      if (!kind) return;
      const tag = kind === 'text' ? el.localName : kind;
      for (let child = el, node = el.parentElement; node; child = node, node = node.parentElement) {
        if (!flexOrGrid(node)) continue;
        if (!byContainer.has(node)) byContainer.set(node, { control: [], image: [], text: [] });
        byContainer.get(node)[kind].push({ i, child, tag });
      }
    });
    for (const group of byParent.values()) {
      for (let a = 0; a < group.length; a++) {
        for (let b = a + 1; b < group.length; b++) visit(group[a], group[b]);
      }
    }
    for (const kinds of byContainer.values()) {
      for (const group of Object.values(kinds)) {
        // All through one child (`#root { display: flex }` around the whole
        // app): no pair, so skip the quadratic walk.
        if (group.every(member => member.child === group[0].child)) continue;
        for (let a = 0; a < group.length; a++) {
          for (let b = a + 1; b < group.length; b++) {
            const i = group[a].i;
            const j = group[b].i;
            if (group[a].child !== group[b].child && group[a].tag === group[b].tag
                && candidates[i].parentElement !== candidates[j].parentElement) {
              visit(i, j);
            }
          }
        }
      }
    }
  }

  function checkAlignment(elements) {
    const candidates = elements.filter(isAlignmentCandidate);
    const rects = candidates.map(el => el.getBoundingClientRect());
    // Findings are kept with their pair and sorted by it, so they come out in
    // document order whatever order the groups were walked in.
    const found = [];
    forEachAlignmentPair(candidates, (i, j) => {
      const a = rects[i];
      const b = rects[j];
      const inRow = a.top < b.bottom && b.top < a.bottom;
      const inColumn = a.left < b.right && b.left < a.right;
      // Boxes overlapping on both axes are stacked, not side by side.
      if (inRow === inColumn) return;
      const diffs = inRow
        ? { top: b.top - a.top, bottom: b.bottom - a.bottom, center: (b.top + b.bottom - a.top - a.bottom) / 2 }
        : { left: b.left - a.left, right: b.right - a.right, center: (b.left + b.right - a.left - a.right) / 2 };
      const edge = Object.keys(diffs).reduce((x, y) => (Math.abs(diffs[y]) < Math.abs(diffs[x]) ? y : x));
      const distance = Math.abs(diffs[edge]);
      if (distance <= 1 || distance > 8) return;
      const direction = inRow ? (diffs[edge] > 0 ? 'lower' : 'higher') : (diffs[edge] > 0 ? 'right' : 'left');
      const relation = inRow ? 'than' : 'of';
      const selectors = [selectorFor(candidates[i]), selectorFor(candidates[j])];
      found.push({
        i,
        j,
        finding: {
          check: 'alignment',
          severity: 'fail',
          selectors,
          values: { axis: inRow ? 'row' : 'column', distance: round2(distance), direction, edge },
          message: `${selectors[1]} is ${round2(distance)}px ${direction} ${relation} ${selectors[0]} ` +
            `in a ${inRow ? 'row' : 'column'} (closest edge: ${edge})`
        }
      });
    });
    found.sort((x, y) => x.i - y.i || x.j - y.j);
    return measured(found.map(f => f.finding));
  }

  // Free width in `el`'s parent: its content width minus the span of the
  // in-flow children (and text) on the same line as `el`, margins included.
  function roomInParent(el) {
    const parent = el.parentElement;
    const pcs = getComputedStyle(parent);
    const content = parent.clientWidth - parseFloat(pcs.paddingLeft) - parseFloat(pcs.paddingRight);
    const line = el.getBoundingClientRect();
    let left = Infinity;
    let right = -Infinity;
    for (const node of parent.childNodes) {
      let box;
      let marginLeft = 0;
      let marginRight = 0;
      if (node.nodeType === Node.ELEMENT_NODE) {
        const cs = getComputedStyle(node);
        if (cs.display === 'none' || isPositioned(cs)) continue;
        box = node.getBoundingClientRect();
        marginLeft = parseFloat(cs.marginLeft) || 0;
        marginRight = parseFloat(cs.marginRight) || 0;
      } else if (node.nodeType === Node.TEXT_NODE && node.textContent.trim()) {
        const range = document.createRange();
        range.selectNodeContents(node);
        box = range.getBoundingClientRect();
      } else {
        continue;
      }
      if (box.width === 0 && box.height === 0) continue;
      if (box.top >= line.bottom || box.bottom <= line.top) continue;
      left = Math.min(left, box.left - marginLeft);
      right = Math.max(right, box.right + marginRight);
    }
    return content - (right - left);
  }

  /*
   * How much wider `el` would need to be to show all its text, or 0 when
   * nothing is cut. A line clamp hides whole lines; spreading them over the
   * clamped lines gives the extra width.
   */
  function textOverflow(el, cs) {
    if (clipsOverflow(cs.overflowX) && el.scrollWidth - el.clientWidth >= 1) {
      return el.scrollWidth - el.clientWidth;
    }
    const clamp = lineClamp(cs);
    if (truncatesY(cs) && el.scrollHeight - el.clientHeight >= 1) {
      const lineHeight = parseFloat(cs.lineHeight) || parseFloat(cs.fontSize) * 1.2;
      const hidden = Math.ceil((el.scrollHeight - el.clientHeight) / lineHeight);
      return (el.clientWidth * hidden) / clamp;
    }
    return 0;
  }

  // Top-level tokens of a grid track list, line names (`[a b]`) dropped.
  function trackTokens(value) {
    const tokens = [];
    let depth = 0;
    let token = '';
    for (const ch of value) {
      if (ch === '(' || ch === '[') depth++;
      if (ch === ')' || ch === ']') depth--;
      if (depth === 0 && /\s/.test(ch)) {
        if (token) tokens.push(token);
        token = '';
      } else {
        token += ch;
      }
    }
    if (token) tokens.push(token);
    return tokens.filter(t => !t.startsWith('['));
  }

  function trackGrows(token) {
    return token === 'auto' || /^[\d.]+fr$/.test(token) || /^minmax\(.*,\s*(auto|[\d.]+fr)\)$/.test(token);
  }

  /*
   * Whether each of the `count` column tracks of a grid container is sized
   * auto or fr (directly or as a minmax() maximum), so it would widen for
   * wider content. getComputedStyle resolves the template to pixels, so the
   * template as written comes from the computed style map. An auto-fill or
   * auto-fit repeat is taken to fill every track the explicit ones leave, so
   * implicit columns after it are misread as repeats; tracks past the
   * template follow grid-auto-columns.
   */
  function growableTracks(container, ccs, count) {
    let template = 'none';
    try {
      template = String(container.computedStyleMap().get('grid-template-columns'));
    } catch (e) {
      return new Array(count).fill(false);
    }
    const explicit = [];
    let autoRepeat = null;
    let autoAt = 0;
    for (const token of template === 'none' ? [] : trackTokens(template)) {
      const m = /^repeat\(\s*([^,]+),(.*)\)$/.exec(token);
      if (!m) {
        explicit.push(token);
        continue;
      }
      const body = trackTokens(m[2]);
      const times = parseInt(m[1], 10);
      if (times > 0) {
        for (let k = 0; k < times; k++) explicit.push(...body);
      } else {
        autoRepeat = body;
        autoAt = explicit.length;
      }
    }
    if (autoRepeat) {
      const times = Math.max(1, Math.floor((count - explicit.length) / autoRepeat.length));
      explicit.splice(autoAt, 0, ...new Array(times).fill(autoRepeat).flat());
    }
    const implicit = trackTokens(ccs.gridAutoColumns);
    return Array.from({ length: count }, (_, k) => trackGrows(k < explicit.length
      ? explicit[k] : implicit[(k - explicit.length) % implicit.length] || 'auto'));
  }

  /*
   * Whether grid item `item` sits in a column track that grows. Tracks are
   * matched to the item by position: their resolved sizes and the column gap
   * laid out from the content edge, shifted for a centered or end-aligned
   * track set (space-between and the like are not modeled).
   */
  function inGrowableTrack(item, container, ccs) {
    const sizes = trackTokens(ccs.gridTemplateColumns).map(parseFloat);
    if (!sizes.length || sizes.some(Number.isNaN)) return false;
    const gap = parseFloat(ccs.columnGap) || 0;
    const cr = container.getBoundingClientRect();
    const contentLeft = cr.left + container.clientLeft + parseFloat(ccs.paddingLeft) - container.scrollLeft;
    const content = container.clientWidth - parseFloat(ccs.paddingLeft) - parseFloat(ccs.paddingRight);
    const free = content - sizes.reduce((s, x) => s + x, 0) - gap * (sizes.length - 1);
    const shift = ccs.justifyContent === 'center' ? free / 2
      : ['end', 'flex-end', 'right'].includes(ccs.justifyContent) ? free : 0;
    const grows = growableTracks(container, ccs, sizes.length);
    const ir = item.getBoundingClientRect();
    let start = contentLeft + shift;
    for (let k = 0; k < sizes.length; k++) {
      const end = start + sizes[k];
      if (grows[k] && start < ir.right - 0.5 && ir.left + 0.5 < end) return true;
      start = end + gap;
    }
    return false;
  }

  const CONTENT_SIZES = ['auto', 'content', 'fit-content', 'max-content', 'min-content'];

  /*
   * How much wider `item` may get before its max-width stops it. Computed
   * width and max-width measure the same box (both follow box-sizing). A
   * max-width that is neither pixels nor a percentage (calc(), a keyword) is
   * not resolved here and leaves no headroom, which errs toward no finding.
   */
  function widthHeadroom(item, ics) {
    if (ics.maxWidth === 'none') return Infinity;
    let max = NaN;
    if (ics.maxWidth.endsWith('px')) {
      max = parseFloat(ics.maxWidth);
    } else if (ics.maxWidth.endsWith('%')) {
      const ccs = getComputedStyle(item.parentElement);
      const content = item.parentElement.clientWidth - parseFloat(ccs.paddingLeft) - parseFloat(ccs.paddingRight);
      max = (content * parseFloat(ics.maxWidth)) / 100;
    }
    return Number.isNaN(max) ? 0 : Math.max(0, max - parseFloat(ics.width));
  }

  // Whether `item` already sits at its max-width, so it cannot widen however
  // much room is around it.
  function atMaxWidth(item, ics) {
    return widthHeadroom(item, ics) < 0.5;
  }

  /*
   * Whether `item`'s width comes from its content rather than from the
   * author: its `width` (and, for a flex item, `flex-basis`) is auto or a
   * content keyword, and no max-width already holds it. An author-set width
   * makes cut text inside it a design choice, not a box that failed to grow.
   * getComputedStyle resolves width to pixels and so cannot tell
   * `width: 200px` from an auto width that came out at 200 px; the computed
   * style map keeps the keyword, as growableTracks relies on for the grid
   * template. Measuring the item's max-content width instead would mean
   * restyling the page under measurement. Without a style map nothing counts
   * as content-sized, so the walk stops and no finding is made.
   */
  function contentSized(item, ics, flex) {
    let map;
    try {
      map = item.computedStyleMap();
    } catch (e) {
      return false;
    }
    if (!CONTENT_SIZES.includes(String(map.get('width')))) return false;
    if (flex && !CONTENT_SIZES.includes(String(map.get('flex-basis')))) return false;
    return !atMaxWidth(item, ics);
  }

  /*
   * Whether `item`, holding cut text, could itself have grown. A flex item of
   * a row-direction container qualifies when there is free room on that main
   * axis (`room`, the free width roomInParent finds beside it) and the item
   * can take it: it has a positive flex-grow below its max-width, or it is
   * content-sized (see contentSized), as a shrink-to-fit .field wrapper is.
   * A grid item qualifies when it is content-sized in a growing column
   * track. A column-direction container's main axis is vertical, where free
   * room gives the text no width.
   */
  function canGrow(item, room) {
    const container = item.parentElement;
    const ics = getComputedStyle(item);
    if (!container || isPositioned(ics) || ics.display === 'contents') return false;
    const ccs = getComputedStyle(container);
    if (/^(inline-)?flex$/.test(ccs.display)) {
      if (!ccs.flexDirection.startsWith('row') || room < 1) return false;
      if (parseFloat(ics.flexGrow) > 0) return !atMaxWidth(item, ics);
      return contentSized(item, ics, true);
    }
    if (/^(inline-)?grid$/.test(ccs.display)) {
      return contentSized(item, ics, false) && inGrowableTrack(item, container, ccs);
    }
    return false;
  }

  /*
   * Truncation with room: cut text whose parent has at least the overflow
   * free. When the parent is too tight but could itself have grown (see
   * canGrow), as a shrink-to-fit .field wrapper in a flex row can, the free
   * room of the parent's container counts too, and so on outward while each
   * step qualifies. The rooms add up, since the text can use what is free in
   * its parent and the parent can widen into what is free around it; each
   * step adds no more than its box's max-width lets it widen. The reported
   * room is that total, and the finding names the outermost box it reached.
   */
  function checkTruncation(elements) {
    const findings = [];
    for (const el of elements) {
      if (!hasLineText(el) || !el.parentElement) continue;
      const overflow = textOverflow(el, getComputedStyle(el));
      if (!overflow) continue;
      let holder = el.parentElement;
      let room = roomInParent(el);
      while (room < overflow && holder.parentElement) {
        const outer = roomInParent(holder);
        if (!canGrow(holder, outer)) break;
        room += Math.max(0, Math.min(outer, widthHeadroom(holder, getComputedStyle(holder))));
        holder = holder.parentElement;
      }
      if (room < overflow) continue;
      const selector = selectorFor(el);
      const values = { overflow: round2(overflow), room: round2(room) };
      let where = 'its parent';
      if (holder !== el.parentElement) {
        values.container = selectorFor(holder);
        where = values.container;
      }
      findings.push({
        check: 'truncation',
        severity: 'fail',
        selectors: [selector],
        values,
        message: `${selector} cuts ${round2(overflow)}px of text while ${where} has ${round2(room)}px free`
      });
    }
    return findings;
  }

  const OFF_SCREEN = 'it is wholly off screen; if it is hidden on purpose, hide it with inert, ' +
    'aria-hidden="true" or visibility:hidden';

  /*
   * Clipping: an element's content (see contentRect) cut by an
   * overflow-hidden or -clip ancestor, or past the bound (see
   * verticalBounds; horizontally the viewport). The distances reported are
   * how far the content extends past. Horizontally that holds for every
   * element; vertically only for positioned elements or those inside a fixed
   * one, since normal-flow content below the fold is reached by scrolling. On
   * an axis where a scrolling ancestor holds the element, neither the
   * clipping ancestors outside that scroller nor the bound can cut it, since
   * it is reached by scrolling; inline content cut by an ellipsis or line
   * clamp is left to the truncation check the same way (see cutBy).
   * Descendants of a reported element are not reported again.
   *
   * Content wholly past the bound is often hidden there on purpose: a skip
   * link, a visually hidden heading, a closed drawer. It is passed when it is
   * declared hidden (inert or aria-hidden) or parked at least a viewport
   * away, as visually hidden text is. Otherwise it fails with a sentence
   * saying how to declare it, and carries the selector of what keyboard
   * focus would land on, so the caller can force focus styles on it and see
   * whether it comes on screen. Its descendants are skipped either way.
   */
  function checkClipping(elements, pageFlowEnd) {
    const vw = document.documentElement.clientWidth;
    const vh = document.documentElement.clientHeight;
    const covered = new Set();
    const findings = [];
    for (const el of elements) {
      if (covered.has(el.parentElement)) {
        covered.add(el);
        continue;
      }
      const { chain, fixed } = containingChain(el);
      const { cut, openX, openY } = cutBy(el, chain);
      const selector = selectorFor(el);
      if (cut) {
        const ancestor = selectorFor(cut.ancestor);
        covered.add(el);
        findings.push({
          check: 'clipping',
          severity: 'fail',
          selectors: [selector, ancestor],
          values: { by: 'ancestor', overflow: cut.over },
          message: `${selector} is cut by ${ancestor} (${describeSides(cut.over)})`
        });
        continue;
      }
      const vertical = (isPositioned(getComputedStyle(el)) || fixed) && openY;
      const rect = contentRect(el);
      const box = { left: 0, right: vw, ...verticalBounds(fixed, pageFlowEnd) };
      const over = sidesPast(rect, box, openX, vertical);
      if (!over) continue;
      covered.add(el);
      const values = { by: 'viewport', overflow: over, viewport: { width: vw, height: vh } };
      let message = `${selector} extends past ${describeBound(over, box, vw, vh)}`;
      const past = whollyPast(rect, box, openX, vertical);
      if (past) {
        if (el.closest('[inert], [aria-hidden="true"]')) continue;
        if (past.some(s => s.gap >= (s.side === 'left' || s.side === 'right' ? vw : vh))) continue;
        message += '; ' + OFF_SCREEN;
        const target = focusTargetOf(el);
        const path = target && targetPathFor(target);
        if (path) values.focusTarget = path;
      }
      findings.push({ check: 'clipping', severity: 'fail', selectors: [selector], values, message });
    }
    return findings;
  }

  function describeSides(over) {
    return Object.entries(over).map(([side, px]) => `${px}px past the ${side}`).join(', ');
  }

  /*
   * What a viewport-bound clipping finding crossed. Left and right are always
   * the viewport's edges. Top and bottom are too when `box` is the viewport
   * itself; otherwise they are the document's (see verticalBounds), and
   * calling them the viewport's would send the reader to the wrong edge.
   */
  function describeBound(over, box, vw, vh) {
    const viewport = `the ${vw}x${vh} viewport`;
    if (box.top === 0 && box.bottom === vh) return `${viewport} (${describeSides(over)})`;
    const pick = sides => Object.fromEntries(Object.entries(over).filter(([side]) => sides.includes(side)));
    const y = pick(['top', 'bottom']);
    const x = pick(['left', 'right']);
    const parts = [];
    if (Object.keys(y).length) parts.push(`the page (${describeSides(y)})`);
    if (Object.keys(x).length) parts.push(`${viewport} (${describeSides(x)})`);
    return parts.join(' and ');
  }

  /*
   * Page overflow: a document wider than the viewport. The element named is
   * the visible one reaching furthest right that no ancestor cuts or scrolls;
   * on a tie the outermost, which comes first in document order. With a
   * scope, only in-scope elements past the viewport's right edge are
   * candidates, and no candidate means no finding: an out-of-scope element
   * reaching farther must neither hide an overflowing in-scope one nor be
   * reported against a scope that does not hold it.
   */
  function checkPageOverflow(elements, scope) {
    const root = document.documentElement;
    if (root.scrollWidth <= root.clientWidth) return [];
    let widest = null;
    let widestRight = -Infinity;
    for (const el of elements) {
      const { chain, fixed } = containingChain(el);
      if (fixed) continue;
      const rect = el.getBoundingClientRect();
      if (scope && rect.right <= root.clientWidth) continue;
      if (chain.some(({ node, cs }) => overhang(rect, node, cs, v => v !== 'visible'))) continue;
      if (rect.right > widestRight) {
        widest = el;
        widestRight = rect.right;
      }
    }
    if (scope && !widest) return [];
    const selectors = widest ? [selectorFor(widest)] : [];
    return [{
      check: 'page-overflow',
      severity: 'fail',
      selectors,
      values: { scrollWidth: root.scrollWidth, clientWidth: root.clientWidth, right: round2(widestRight) },
      message: `the page is ${root.scrollWidth}px wide in a ${root.clientWidth}px viewport` +
        (widest ? `; ${selectors[0]} reaches furthest, to ${round2(widestRight)}px` : '')
    }];
  }

  // Computed colors in sRGB serialize as rgb()/rgba(), comma- or
  // space-separated; anything else (oklch, color()) returns null.
  function parseColor(value) {
    const m = /^rgba?\(([^)]*)\)$/.exec(value.trim());
    if (!m) return null;
    const parts = m[1].split(/[\s,/]+/).filter(Boolean).map(parseFloat);
    if (parts.length < 3 || parts.some(Number.isNaN)) return null;
    return { r: parts[0], g: parts[1], b: parts[2], a: parts.length > 3 ? parts[3] : 1 };
  }

  function composite(top, below) {
    const mix = k => top[k] * top.a + below[k] * (1 - top.a);
    return { r: mix('r'), g: mix('g'), b: mix('b'), a: 1 };
  }

  function luminance(c) {
    const lin = v => {
      const s = v / 255;
      return s <= 0.04045 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }

  function contrastRatio(a, b) {
    const la = luminance(a);
    const lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
  }

  function cssColor(c) {
    return `rgb(${Math.round(c.r)}, ${Math.round(c.g)}, ${Math.round(c.b)})`;
  }

  /*
   * The opaque color behind `el`'s text, or { review } naming why it cannot
   * be known. It walks the DOM ancestors, compositing semi-transparent
   * backgrounds over the next one below, down to the first opaque one or the
   * white page. An image, gradient, filter or opacity below 1 on the way
   * changes what lies under the glyphs in ways one color cannot represent.
   * `node` is the opaque ancestor reached, or null for the page.
   */
  function resolvedBackground(el) {
    const layers = [];
    let node = el;
    for (; node; node = node.parentElement) {
      const cs = getComputedStyle(node);
      if (cs.backgroundImage !== 'none') return { review: 'text over a background image or gradient' };
      if (cs.filter !== 'none') return { review: 'text under a filter' };
      if (parseFloat(cs.opacity) < 1) return { review: 'text under opacity below 1' };
      const bg = parseColor(cs.backgroundColor);
      if (!bg) return { review: `unresolvable background color ${cs.backgroundColor}` };
      if (bg.a > 0) layers.push(bg);
      if (bg.a >= 1) break;
    }
    let color = { r: 255, g: 255, b: 255, a: 1 };
    for (let i = layers.length - 1; i >= 0; i--) color = composite(layers[i], color);
    return { color, node };
  }

  const REPLACED = new Set(['IMG', 'VIDEO', 'CANVAS', 'PICTURE', 'IFRAME', 'OBJECT', 'EMBED']);

  function paints(node) {
    if (REPLACED.has(node.tagName) || node instanceof SVGElement) return true;
    const cs = getComputedStyle(node);
    if (cs.backgroundImage !== 'none') return true;
    const bg = parseColor(cs.backgroundColor);
    return !bg || bg.a > 0;
  }

  function rendersPseudo(cs) {
    return cs.content !== 'none' && cs.content !== 'normal' && cs.display !== 'none' &&
      cs.visibility === 'visible' && parseFloat(cs.opacity) > 0;
  }

  /*
   * A pseudo-element has no box of its own to read, so this stands in a box
   * that holds it in the usual cases: the containing block for an absolutely
   * positioned or fixed one (the nearest ancestor-or-host that forms it, else
   * the root's box or the viewport), and the host's box otherwise. Negative
   * insets, relative offsets or negative margins can still carry it outside.
   * An absolute or fixed one sized and placed by pixel lengths gets its own
   * border box instead (positionedBox), so a positioned icon a button draws
   * with its own ::before leaves the button's label measured; any other one
   * keeps the larger containing-block box. A static one's host box also holds
   * the host's in-flow text, which sits beside the pseudo-element rather than
   * over it, so imageUnderlay consults that box only for displaced text.
   */
  function pseudoBox(host, cs, pseudo) {
    if (cs.position === 'absolute' || cs.position === 'fixed') {
      let block = null;
      for (let node = host; node && node !== document.documentElement; node = node.parentElement) {
        const ncs = getComputedStyle(node);
        if (formsContainingBlock(ncs) || (cs.position === 'absolute' && ncs.position !== 'static')) {
          block = node;
          break;
        }
      }
      const own = positionedBox(host, cs, pseudo, block);
      if (own) return own;
      if (block) return block.getBoundingClientRect();
      if (cs.position === 'fixed') {
        const root = document.documentElement;
        return { left: 0, top: 0, right: root.clientWidth, bottom: root.clientHeight };
      }
      return document.documentElement.getBoundingClientRect();
    }
    return host.getBoundingClientRect();
  }

  /*
   * The border box of an absolute or fixed pseudo-element, or null when it
   * cannot be computed exactly, so the caller keeps the containing-block box.
   * Each axis needs exactly one inset: with both set the box is
   * over-constrained and which one wins depends on direction and writing
   * mode. Chromium reports an unset inset of a positioned box as a resolved
   * pixel value, so the authored rules say which insets are set, and
   * authoredPx that the size and those insets are plain pixel lengths.
   * Computed width and height follow box-sizing. The origin is the
   * containing block's padding box, or the viewport for a fixed one with no
   * containing block. Left as null: escaping paint, an absolute one with no
   * positioned ancestor (the initial containing block), an inline containing
   * block (its box spans line fragments), a scrolling one (its scrollbar
   * narrows the padding box), an animated pseudo-element, and a scaled,
   * rotated, zoomed or motion-path chain, whose rects no longer match the
   * authored lengths.
   */
  const LOGICAL_INSETS = ['inset-inline', 'inset-block', 'inset-inline-start', 'inset-inline-end',
    'inset-block-start', 'inset-block-end'];
  function positionedBox(host, cs, pseudo, block) {
    if (paintCanEscape(cs) || (!block && cs.position === 'absolute')) return null;
    if (block) {
      const bcs = getComputedStyle(block);
      if (bcs.display === 'inline' || /auto|scroll/.test(bcs.overflowX + bcs.overflowY)) return null;
    }
    if (cs.zoom !== '1') return null;
    // Keyframes and transitions can set an inset or size the rule walk never
    // reads, so an animated pseudo-element keeps the larger box.
    if (cs.animationName.split(',').some(name => name.trim() !== 'none') ||
      host.getAnimations({ subtree: true }).some(a => a.effect && a.effect.target === host &&
        a.effect.pseudoElement === pseudo)) {
      return null;
    }
    for (let node = host; node; node = node.parentElement) {
      const ncs = getComputedStyle(node);
      if (ncs.transform !== 'none' || ncs.rotate !== 'none' || ncs.scale !== 'none' || ncs.zoom !== '1' ||
        ncs.offsetPath !== 'none') {
        return null;
      }
    }
    const rules = pseudoRules(host, pseudo);
    if (!rules) return null;
    const set = prop => rules.some(style => style.getPropertyValue(prop) !== '');
    // A var() in the inset shorthand leaves its longhands reading empty.
    if (LOGICAL_INSETS.some(set) || rules.some(style => style.getPropertyValue('inset').includes('var('))) {
      return null;
    }
    if (set('left') === set('right') || set('top') === set('bottom')) return null;
    const x = set('left') ? 'left' : 'right';
    const y = set('top') ? 'top' : 'bottom';
    if (!authoredPx(host, pseudo, ['width', 'height', x, y])) return null;
    if (!PX.test(cs.width) || !PX.test(cs.height)) return null;
    const n = prop => parseFloat(cs[prop]);
    let width = n('width');
    let height = n('height');
    if (cs.boxSizing !== 'border-box') {
      width += n('paddingLeft') + n('paddingRight') + n('borderLeftWidth') + n('borderRightWidth');
      height += n('paddingTop') + n('paddingBottom') + n('borderTopWidth') + n('borderBottomWidth');
    }
    let pad;
    if (block) {
      const r = block.getBoundingClientRect();
      const bcs = getComputedStyle(block);
      // An overflow: hidden block can still be scrolled by script.
      pad = {
        left: r.left + parseFloat(bcs.borderLeftWidth) - block.scrollLeft,
        top: r.top + parseFloat(bcs.borderTopWidth) - block.scrollTop,
        right: r.right - parseFloat(bcs.borderRightWidth) - block.scrollLeft,
        bottom: r.bottom - parseFloat(bcs.borderBottomWidth) - block.scrollTop
      };
    } else {
      const root = document.documentElement;
      pad = { left: 0, top: 0, right: root.clientWidth, bottom: root.clientHeight };
    }
    const left = x === 'left' ? pad.left + n('left') + n('marginLeft')
      : pad.right - n('right') - n('marginRight') - width;
    const top = y === 'top' ? pad.top + n('top') + n('marginTop')
      : pad.bottom - n('bottom') - n('marginBottom') - height;
    // A NaN edge would make every overlap comparison false, a silent pass;
    // the containing block's box keeps the label under review instead.
    if (![left, top, width, height].every(Number.isFinite)) return null;
    return { left, top, right: left + width, bottom: top + height };
  }

  /*
   * Whether every stylesheet rule that targets `host`'s `pseudo` declares
   * each of `props` as a pixel length or not at all. Chromium's computed
   * style resolves a percentage or calc() width to pixels, so only the
   * authored rules show whether the value is a plain length.
   */
  const PX = /^-?\d+(\.\d+)?px$/;
  function authoredPx(host, pseudo, props) {
    const rules = pseudoRules(host, pseudo);
    return rules !== null && rules.every(style => props.every(prop => {
      const value = style.getPropertyValue(prop).trim();
      return value === '' || PX.test(value);
    }));
  }

  /*
   * The declarations of every stylesheet rule whose selector, with a trailing
   * `pseudo` removed, matches `host`, or null when that cannot be told: a
   * sheet whose rules cannot be read (cross-origin), a rule this does not
   * evaluate (nested style rules, or a grouping rule other than @media,
   * @supports, @layer, @keyframes and @page, such as @container or
   * @scope), a selector naming the pseudo-element before a further pseudo
   * class, or a shadow host, whose own shadow tree can style it through
   * :host. Media and @supports conditions are checked, and a rule outside
   * them is left out. @keyframes and @page are skipped: their children are
   * keyframe and page-margin rules, which never style an element.
   */
  function pseudoRules(host, pseudo) {
    if (host.shadowRoot) return null;
    const name = pseudo.replace(/^::/, '');
    const tail = new RegExp(`::?${name}$`, 'i');
    const named = new RegExp(`:${name}(?![\\w-])`, 'i');
    const styles = [];
    const visit = list => {
      for (const rule of list) {
        if (rule instanceof CSSStyleRule) {
          if (rule.cssRules && rule.cssRules.length) return false;
          for (const selector of splitSelectors(rule.selectorText)) {
            let base = selector.replace(tail, '');
            if (base === selector) {
              if (named.test(selector)) return false;
              continue;
            }
            if (base === '' || /[\s>+~]$/.test(base)) base += '*';
            if (host.matches(base)) {
              styles.push(rule.style);
              break;
            }
          }
        } else if (rule instanceof CSSImportRule) {
          if (rule.styleSheet && matchMedia(rule.media.mediaText).matches && !visit(rule.styleSheet.cssRules)) {
            return false;
          }
        } else if (rule instanceof CSSMediaRule) {
          if (matchMedia(rule.media.mediaText).matches && !visit(rule.cssRules)) return false;
        } else if (rule instanceof CSSSupportsRule) {
          if (CSS.supports(rule.conditionText) && !visit(rule.cssRules)) return false;
        } else if (rule instanceof CSSLayerBlockRule) {
          if (!visit(rule.cssRules)) return false;
        } else if (rule instanceof CSSKeyframesRule || rule instanceof CSSPageRule) {
          continue;
        } else if (rule.cssRules) {
          return false;
        }
      }
      return true;
    };
    try {
      for (const sheet of [...document.styleSheets, ...document.adoptedStyleSheets]) {
        if (sheet.disabled || !matchMedia(sheet.media.mediaText).matches) continue;
        if (!visit(sheet.cssRules)) return null;
      }
    } catch (e) {
      return null;
    }
    return styles;
  }

  // A selector list split at its top-level commas.
  function splitSelectors(text) {
    const parts = [];
    let depth = 0;
    let start = 0;
    let quote = '';
    for (let i = 0; i < text.length; i++) {
      const c = text[i];
      if (quote) {
        if (c === '\\') i++;
        else if (c === quote) quote = '';
      } else if (c === '"' || c === "'") quote = c;
      else if (c === '(' || c === '[') depth++;
      else if (c === ')' || c === ']') depth--;
      else if (c === ',' && depth === 0) {
        parts.push(text.slice(start, i).trim());
        start = i + 1;
      }
    }
    parts.push(text.slice(start).trim());
    return parts;
  }

  /*
   * Whether a pseudo-element's paint can reach past its layout box, and so
   * under text beside it. Shadows (box and text) and outlines draw outside
   * the box; a filter can spread paint (blur, drop-shadow); transform and the
   * individual translate, rotate and scale properties, and offset-path,
   * move or grow it;
   * border-image-outset pushes a border image out, so any border image
   * counts; a negative margin lets the box overlap its neighbor. Chromium
   * reports each unset property as the computed string 'none'. Anything else
   * counts, even an identity value such as `translate: 0`, so the check errs
   * toward review.
   */
  const ESCAPING_PAINT = ['boxShadow', 'textShadow', 'filter', 'transform', 'translate', 'rotate', 'scale',
    'borderImageSource', 'outlineStyle', 'offsetPath'];
  /*
   * Whether a computed `content` value can draw glyphs: a quoted string of at
   * least one character, a counter() / counters() / attr() item, or an
   * open-quote or close-quote keyword, before any top-level `/`
   * (no-open-quote and no-close-quote draw nothing).
   * What follows the slash is alternative text for
   * assistive technology and is never painted. Chromium reports `"" ""` as
   * `""` but keeps `"" / "alt"` whole, so the slash has to be found outside
   * the quotes and parentheses.
   */
  function contentDrawsText(content) {
    let i = 0;
    while (i < content.length) {
      const c = content[i];
      if (c === '/') return false;
      if (c === '"' || c === "'") {
        let j = i + 1;
        while (j < content.length && content[j] !== c) j += content[j] === '\\' ? 2 : 1;
        if (j > i + 1) return true;
        i = j + 1;
      } else if (/[a-z]/i.test(c)) {
        let j = i;
        while (j < content.length && /[\w-]/.test(content[j])) j++;
        if (content[j] === '(') {
          if (/^(counters?|attr)$/i.test(content.slice(i, j))) return true;
          // Skip the argument list, which may hold strings with parentheses.
          for (let depth = 0; j < content.length; j++) {
            const d = content[j];
            if (d === '"' || d === "'") {
              for (j++; j < content.length && content[j] !== d; j += content[j] === '\\' ? 2 : 1);
            } else if (d === '(') depth++;
            else if (d === ')' && --depth === 0) { j++; break; }
          }
        } else if (/^(open|close)-quote$/i.test(content.slice(i, j))) return true;
        i = j;
      } else {
        i++;
      }
    }
    return false;
  }
  function paintCanEscape(pcs) {
    // text-shadow is inherited, so an empty pseudo-element reports its host's
    // shadow although it has no glyphs to cast one.
    const hasText = contentDrawsText(pcs.content);
    return ESCAPING_PAINT.some(p => (p === 'textShadow' && !hasText ? false : pcs[p] !== 'none')) ||
      ['marginTop', 'marginRight', 'marginBottom', 'marginLeft'].some(m => parseFloat(pcs[m]) < 0);
  }

  /*
   * Every image-like layer on the page and the box it may paint in: replaced
   * content, an <svg> holding an <image>, a background image or gradient, and
   * a ::before or ::after that draws one or a background color. A
   * pseudo-element's color counts because neither the ancestor walk nor hit
   * testing ever sees a pseudo-element, so a scrim drawn by one would leave
   * the text measured against the page; real elements' colors are left to
   * those two. A static pseudo-element whose host is not a grid and whose
   * paint stays in its layout box (paintCanEscape) is marked `flow`: in
   * normal flow it sits beside in-flow text and cannot lie under it, so it
   * counts only for displaced text (displacedFrom), such as an absolutely
   * positioned caption over a hero's ::before block. A grid item can be
   * placed into the same cell as the text, so a grid host's one is an
   * ordinary layer, as is one whose paint can escape. `element` is set for
   * the elements themselves, so a text's own ancestors can be left out
   * (their background images are the ancestor
   * walk's to see); pseudo-element layers, which name their `host`, are kept
   * even on ancestors, as a hero's ::before is one. Collected once per
   * measure(), not once per text element.
   */
  function imagePaint() {
    const layers = [];
    const all = [document.documentElement, document.body, ...document.body.querySelectorAll('*')];
    for (const node of all) {
      if (node.ownerSVGElement) continue;
      const cs = getComputedStyle(node);
      const image = REPLACED.has(node.tagName) || cs.backgroundImage !== 'none' ||
        (node.localName === 'svg' && node.querySelector('image') !== null);
      if (image && isVisible(node)) {
        layers.push({ element: node, box: node.getBoundingClientRect(), pseudo: '', kind: 'an image' });
      }
      if (!node.getClientRects().length) continue;
      for (const pseudo of ['::before', '::after']) {
        const pcs = getComputedStyle(node, pseudo);
        if (!rendersPseudo(pcs)) continue;
        const flow = pcs.position === 'static' && cs.display !== 'grid' && cs.display !== 'inline-grid' &&
          !paintCanEscape(pcs);
        // An unparsable color (oklch, color()) may be opaque, so it counts.
        const color = parseColor(pcs.backgroundColor);
        const kind = pcs.backgroundImage !== 'none' ? 'an image' : !color || color.a > 0 ? 'a color layer' : '';
        if (kind) layers.push({ host: node, box: pseudoBox(node, pcs, pseudo), pseudo, kind, flow });
      }
    }
    return layers;
  }

  // The boxes of `el`'s own text, not its whole box, so an icon beside a
  // label inside a button does not count as lying under the label.
  function ownTextRects(el) {
    const rects = [];
    const range = document.createRange();
    for (const child of el.childNodes) {
      if (child.nodeType !== Node.TEXT_NODE || !child.textContent.trim()) continue;
      range.selectNodeContents(child);
      rects.push(...range.getClientRects());
    }
    return rects;
  }

  // Overlap of more than 1 px on both axes, so boxes that only touch, or
  // meet within subpixel rounding, do not count.
  function overlaps(a, b) {
    return Math.min(a.right, b.right) - Math.max(a.left, b.left) > 1 &&
      Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 1;
  }

  /*
   * Whether `el` has left the normal-flow place it shares with `host`: `el`,
   * or an ancestor below the nearest element holding both, is positioned
   * absolute, fixed or sticky, offset by position: relative, transformed or
   * pulled by a negative margin. Only then can its text lie over a static
   * pseudo-element `host` draws. Like paintCanEscape, any value other than
   * 'none' counts, even an identity one, so the check errs toward review.
   */
  const DISPLACING = ['transform', 'translate', 'rotate', 'scale', 'offsetPath'];
  const SIDES = ['top', 'right', 'bottom', 'left'];
  const MARGINS = ['marginTop', 'marginRight', 'marginBottom', 'marginLeft'];
  function displacedFrom(el, host) {
    const hostLine = new Set();
    for (let node = host; node; node = node.parentElement) hostLine.add(node);
    for (let node = el; node && !hostLine.has(node); node = node.parentElement) {
      const cs = getComputedStyle(node);
      if (cs.position === 'absolute' || cs.position === 'fixed' || cs.position === 'sticky') return true;
      if (cs.position === 'relative' && SIDES.some(side => (parseFloat(cs[side]) || 0) !== 0)) return true;
      if (DISPLACING.some(p => cs[p] !== 'none')) return true;
      if (MARGINS.some(m => parseFloat(cs[m]) < 0)) return true;
    }
    return false;
  }

  /*
   * The reason `el`'s text needs review when any layer from imagePaint meets
   * its text, or ''. Geometry only, so it also sees what hit testing cannot:
   * content with pointer-events: none, pseudo-element layers, and an image
   * under part of the text away from the sampled center. Paint order is not
   * judged, and a layer drawn over the text counts too, which can only turn
   * a measured result into review. A `flow` layer (a static pseudo-element)
   * counts only when the text is displaced from its host, since in-flow text
   * sits beside such a layer; the displacement walk runs only for the flow
   * layers the text overlaps.
   */
  function imageUnderlay(el, layers) {
    const ancestors = new Set();
    for (let node = el; node; node = node.parentElement) ancestors.add(node);
    const rects = ownTextRects(el);
    for (const layer of layers) {
      if (layer.element && ancestors.has(layer.element)) continue;
      if (!rects.some(r => overlaps(r, layer.box))) continue;
      if (layer.flow && !displacedFrom(el, layer.host)) continue;
      return `text over ${layer.kind} in ${selectorFor(layer.element || layer.host)}${layer.pseudo}`;
    }
    return '';
  }

  // `rect` clipped to the viewport, or null when none of it shows.
  function visiblePart(rect) {
    const left = Math.max(rect.left, 0);
    const right = Math.min(rect.right, document.documentElement.clientWidth);
    const top = Math.max(rect.top, 0);
    const bottom = Math.min(rect.bottom, document.documentElement.clientHeight);
    return right > left && bottom > top ? { x: (left + right) / 2, y: (top + bottom) / 2 } : null;
  }

  /*
   * A point inside box `i` of `el` that elementsFromPoint can reach. A box
   * outside the viewport (below the fold, or right of it on a wide page) is
   * scrolled to the middle of the viewport first, since hit testing sees only
   * the viewport. The scroll is instant, so `scroll-behavior: smooth` cannot
   * turn it into an animation, and the box is read again afterwards because
   * the page may not scroll as far as asked (its end, scroll snapping).
   * Returns null when the box still does not show, as for a fixed element
   * placed off screen or a page that hides its overflow on that axis.
   */
  function hitPoint(el, i) {
    const rect = el.getClientRects()[i];
    const point = visiblePart(rect);
    if (point) return point;
    window.scrollTo({
      left: window.scrollX + (rect.left + rect.right) / 2 - document.documentElement.clientWidth / 2,
      top: window.scrollY + (rect.top + rect.bottom) / 2 - document.documentElement.clientHeight / 2,
      behavior: 'instant'
    });
    return visiblePart(el.getClientRects()[i]);
  }

  /*
   * The ancestor walk cannot see a positioned overlay that is not an
   * ancestor, such as an opaque <div> placed under the text, and would then
   * measure against the page. Image layers and pseudo-element color layers
   * are found by imageUnderlay; this catches elements' plain color ones. It
   * hit tests the center of each of the element's boxes and looks at what is
   * stacked below the element and above the resolved background node. Anything there that is not an ancestor and
   * paints (replaced content, a background color or image) means the
   * background is not known. When the element itself is not in the hit list
   * (it has pointer-events: none), every painting non-ancestor at the point
   * counts, since its order relative to the text is unknown. Still not seen:
   * an element's color layer that covers only part of the text away from
   * each box center, has pointer-events: none, or sits in a box hitPoint
   * cannot bring into view. This may scroll the page;
   * checkContrast restores the position.
   */
  function foreignUnderlay(el, bgNode) {
    const ancestors = new Set();
    for (let node = el; node; node = node.parentElement) ancestors.add(node);
    const count = el.getClientRects().length;
    for (let i = 0; i < count; i++) {
      const point = hitPoint(el, i);
      if (!point) continue;
      const stack = document.elementsFromPoint(point.x, point.y);
      const start = stack.indexOf(el) + 1;
      for (let j = start; j < stack.length && stack[j] !== bgNode; j++) {
        const node = stack[j];
        if (ancestors.has(node) || !paints(node)) continue;
        return `text over ${selectorFor(node.ownerSVGElement || node)}, painted below it`;
      }
    }
    return '';
  }

  /*
   * Contrast of each element's own text against its resolved background:
   * 4.5:1, or 3:1 for large text (at least 24 px, or 18.66 px at weight 700
   * or more, the CSS sizes of 18 pt and bold 14 pt). Text whose background
   * cannot be resolved is listed as needs-review, never passed or failed.
   * Hit testing scrolls the page to reach text outside the viewport, so the
   * scroll position is put back however the loop ends. measure() runs this
   * after the checks that read viewport-relative geometry. Scrolling is
   * synchronous, but the page's own scroll listeners and intersection
   * observers may still run afterwards, once measure() has returned.
   */
  function checkContrast(elements) {
    const findings = [];
    const scrollX = window.scrollX;
    const scrollY = window.scrollY;
    try {
      contrastFindings(elements, findings);
    } finally {
      window.scrollTo({ left: scrollX, top: scrollY, behavior: 'instant' });
    }
    return findings;
  }

  function contrastFindings(elements, findings) {
    const texts = elements.filter(hasOwnText);
    // Every box is read before hit testing scrolls the page, so text and
    // image boxes are compared at one scroll position.
    const layers = imagePaint();
    const underImage = new Map(texts.map(el => [el, imageUnderlay(el, layers)]));
    for (const el of texts) {
      const cs = getComputedStyle(el);
      const selector = selectorFor(el);
      const bg = resolvedBackground(el);
      if (!bg.review) bg.review = underImage.get(el) || foreignUnderlay(el, bg.node);
      // -webkit-text-fill-color is what paints the glyphs; it computes to
      // `color` unless set.
      const fill = cs.getPropertyValue('-webkit-text-fill-color') || cs.color;
      const fg = parseColor(fill);
      const review = bg.review || (fg ? '' : `unresolvable text color ${fill}`);
      if (review) {
        findings.push({
          check: 'contrast',
          severity: 'needs-review',
          selectors: [selector],
          values: { reason: review },
          message: `${selector}: contrast not measured (${review}); check the capture`
        });
        continue;
      }
      const size = parseFloat(cs.fontSize);
      const weight = parseInt(cs.fontWeight, 10) || 400;
      const large = size >= 24 || (size >= 18.66 && weight >= 700);
      const required = large ? 3 : 4.5;
      const text = composite(fg, bg.color);
      const ratio = contrastRatio(text, bg.color);
      if (ratio >= required) continue;
      findings.push({
        check: 'contrast',
        severity: 'fail',
        selectors: [selector],
        values: { ratio: round2(ratio), required, color: cssColor(text), background: cssColor(bg.color),
          fontSize: size, fontWeight: weight },
        message: `${selector} has contrast ${round2(ratio)}:1, below the ${required}:1 its ` +
          `${size}px weight-${weight} text needs (${cssColor(text)} on ${cssColor(bg.color)})`
      });
    }
  }

  const LEAKED_TOKEN = /^(?:undefined|NaN|null)$|[:=]\s*(?:undefined|NaN|null)$/;
  const HEX_RUN = /[0-9a-fA-F]{32,}/;

  /*
   * What a template prints for a value it was never meant to show: an
   * object's default string, a bare missing value (alone, or after a label's
   * `:` or `=`), or a hash or id of 32 or more hexadecimal characters.
   */
  function leakedKind(text) {
    if (text.includes('[object Object]')) return 'object';
    if (LEAKED_TOKEN.test(text)) return 'missing value';
    if (HEX_RUN.test(text)) return 'hexadecimal run';
    return null;
  }

  function checkLeakedValues(elements) {
    const findings = [];
    for (const el of elements) {
      for (const child of el.childNodes) {
        if (child.nodeType !== Node.TEXT_NODE) continue;
        const text = child.textContent.trim();
        const kind = text && leakedKind(text);
        if (!kind) continue;
        const selector = selectorFor(el);
        const shown = text.length > 80 ? text.slice(0, 77) + '...' : text;
        findings.push({
          check: 'leaked-values',
          severity: 'fail',
          selectors: [selector],
          values: { kind, text: shown },
          message: `${selector} shows a leaked ${kind}: "${shown}"`
        });
      }
    }
    return findings;
  }

  function measured(findings) {
    return { status: 'measured', reason: '', findings };
  }

  // Parts of an inline SVG are measured as the svg element itself.
  function visibleElements() {
    return Array.from(document.body.querySelectorAll('*'))
      .filter(el => !el.ownerSVGElement && isVisible(el));
  }

  function measure(options) {
    const scope = (options && options.scope) || null;
    const visible = visibleElements();
    const scoped = visible.filter(el => inScope(el, scope));
    const pageFlowEnd = flowEnd(visible);
    const checks = {
      alignment: checkAlignment(scoped),
      truncation: measured(checkTruncation(scoped)),
      clipping: measured(checkClipping(scoped, pageFlowEnd)),
      'page-overflow': measured(checkPageOverflow(scoped, scope))
    };
    // visibleElements() starts below body, so text placed directly in body
    // would otherwise reach neither text check.
    const textual = inScope(document.body, scope) && isVisible(document.body) && hasOwnText(document.body)
      ? [document.body, ...scoped] : scoped;
    // Last among the geometry checks: it scrolls the page while it runs.
    checks.contrast = measured(checkContrast(textual));
    checks['leaked-values'] = measured(checkLeakedValues(textual));
    return { checks };
  }

  /*
   * For each selector, whether the first element it matches lies inside the
   * clipping check's bound as read now (true or false), or null when it
   * matches nothing. Unlike checkClipping it ignores scrolling and clipping
   * ancestors, so a caller can re-ask about a finding after changing the
   * page's state. A selector querySelector rejects throws.
   *
   * With options.settle, each element is read where its animations end: the
   * running animations on the element, its ancestors and its pseudo-elements
   * are moved to their end, the element is read, and they are moved back
   * before the next selector. A skip link that slides in over 200 ms would
   * otherwise read as still off screen right after the focus that starts it.
   * Paused, idle, finished and endless animations are left alone, as are
   * animations elsewhere on the page, so the page end can grow only by what
   * this element's own chain does. The animations are moved back in the same
   * call, by assigning their times directly: pause() and play() would leave
   * them pending with a new ready promise, which the page can observe.
   */
  function onScreen(selectors, options) {
    const settle = Boolean(options && options.settle);
    const inBound = (el, pageFlowEnd) => {
      const { fixed } = containingChain(el);
      const vertical = isPositioned(getComputedStyle(el)) || fixed;
      const box = { left: 0, right: document.documentElement.clientWidth, ...verticalBounds(fixed, pageFlowEnd) };
      return sidesPast(contentRect(el), box, true, vertical) === null;
    };
    const sharedFlowEnd = settle ? null : flowEnd(visibleElements());
    return selectors.map(selector => {
      const el = document.querySelector(selector);
      if (!el) return null;
      if (!settle) return inBound(el, sharedFlowEnd);
      // Declared before the try and filled inside it, so a throw part way
      // through seekToEnd still restores the animations it had already moved.
      const moved = [];
      try {
        seekToEnd(el, moved);
        return inBound(el, flowEnd(visibleElements()));
      } finally {
        // Assigning the old currentTime back would recompute startTime from
        // the timeline time, which can land a rounding step away from the
        // original, so an animation that had a startTime gets that back. At a
        // zero playback rate the seek set a hold time that a startTime
        // assignment leaves in place, and assigning currentTime there sets
        // only the hold time, so that one gets its currentTime back.
        for (const [animation, startTime, time] of moved) {
          if (startTime !== null && animation.playbackRate !== 0) animation.startTime = startTime;
          else animation.currentTime = time;
        }
      }
    });
  }

  // Moves the running, finite animations of el and its ancestors to where
  // they end (the start, for one playing backwards), pushing each onto `moved`
  // with the start time and current time it had. A pseudo-element's animation
  // reports its host as the target. A scroll- or view-driven animation is left
  // alone: its time is a progress value, and assigning a number throws.
  function seekToEnd(el, moved) {
    const chain = new Set();
    for (let node = el; node; node = node.parentElement) chain.add(node);
    for (const animation of document.getAnimations()) {
      const effect = animation.effect;
      if (!effect || !chain.has(effect.target)) continue;
      if (!(animation.timeline instanceof DocumentTimeline)) continue;
      if (animation.playState !== 'running' || animation.currentTime === null) continue;
      const target = animation.playbackRate >= 0 ? effect.getComputedTiming().endTime : 0;
      if (!Number.isFinite(target)) continue;
      moved.push([animation, animation.startTime, animation.currentTime]);
      animation.currentTime = target;
    }
  }

  globalThis.uiMeasure = { measure, onScreen };
})();
