import { type Ref } from "vue";

/**
 * Modern Web Guidance native <dialog> helper:
 * - Uses showModal() for true modal focus containment & top-layer
 * - Resets returnValue on close to avoid stale values across browsers
 * - Provides pointer-coordinate light-dismiss fallback when `closedby="any"` is unsupported
 */
export function useNativeDialog(dialogRef: Ref<HTMLDialogElement | null>) {
  let pressedOutside = false;

  function isOutside(e: PointerEvent, el: HTMLDialogElement) {
    const r = el.getBoundingClientRect();
    return e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom;
  }

  function open() {
    const el = dialogRef.value;
    if (el && !el.open) {
      el.showModal();
    }
  }

  function close() {
    const el = dialogRef.value;
    if (el?.open) {
      el.close();
    }
  }

  function onClose() {
    if (dialogRef.value) {
      dialogRef.value.returnValue = "";
    }
  }

  function onPointerDown(e: PointerEvent) {
    const el = dialogRef.value;
    if (!el || "closedBy" in HTMLDialogElement.prototype) return;
    pressedOutside = isOutside(e, el);
  }

  function onPointerUp(e: PointerEvent) {
    const el = dialogRef.value;
    if (!el || "closedBy" in HTMLDialogElement.prototype) return;
    if (pressedOutside && isOutside(e, el)) {
      el.close();
    }
    pressedOutside = false;
  }

  return { open, close, onClose, onPointerDown, onPointerUp };
}
