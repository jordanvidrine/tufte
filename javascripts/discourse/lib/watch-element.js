/**
 * Calls `onChange` with the element `find` returns, now and whenever it
 * changes as `container`'s subtree re-renders. Chat's headers have no outlet
 * for more buttons, so the theme renders its own into whichever header is
 * showing.
 *
 * @param {HTMLElement} container - The subtree to observe.
 * @param {() => (HTMLElement | null)} find - Looks up the element.
 * @param {(element: HTMLElement | null) => void} onChange
 * @returns {() => void} Stops observing.
 */
export function watchElement(container, find, onChange) {
  let current;
  const update = () => {
    const element = find() ?? null;
    if (element !== current) {
      current = element;
      onChange(element);
    }
  };

  update();
  const observer = new MutationObserver(update);
  observer.observe(container, { childList: true, subtree: true });
  return () => observer.disconnect();
}
