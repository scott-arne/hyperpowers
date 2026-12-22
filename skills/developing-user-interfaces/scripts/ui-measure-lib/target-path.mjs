// Resolves a focus target from the page code to a CDP node id. A target in the
// light DOM is one selector; a target inside open shadow roots is a path, the
// outermost host's selector in the document followed by one selector per
// shadow root, since no single selector crosses a shadow boundary.

/**
 * Returns the node id of `target`, a selector or a target path, starting from
 * `root`, the node DOM.getDocument returned with depth -1 and pierce set (so
 * every shadow root already has a node id). Throws when a step matches no
 * element or a host along the path has no open shadow root.
 */
export async function resolveTargetPath(send, root, target) {
  const items = Array.isArray(target) ? target : [target];
  const missing = () => new Error(`the focus target ${items.join(' >>> ')} matches no element`);
  let scope = root.nodeId;
  let nodeId = 0;
  for (const [i, selector] of items.entries()) {
    if (i > 0) {
      const { node } = await send('DOM.describeNode', { nodeId, depth: 1, pierce: true });
      scope = node.shadowRoots?.[0]?.nodeId;
      if (!scope) throw missing();
    }
    ({ nodeId } = await send('DOM.querySelector', { nodeId: scope, selector }));
    if (!nodeId) throw missing();
  }
  return nodeId;
}
