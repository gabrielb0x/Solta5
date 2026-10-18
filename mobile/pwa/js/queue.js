/** Simple asynchronous FIFO queue — a replacement for asyncio.Queue from the Python version. */
export class AsyncQueue {
  constructor() {
    this._items = [];
    this._waiters = [];
  }

  put(item) {
    if (this._waiters.length) {
      this._waiters.shift()(item);
    } else {
      this._items.push(item);
    }
  }

  get empty() {
    return this._items.length === 0;
  }

  /** Take one item without waiting (throws if empty) — analogous to get_nowait(). */
  getNowait() {
    if (!this._items.length) throw new Error("queue empty");
    return this._items.shift();
  }

  /** Take an item, waiting up to timeoutMs (or indefinitely if not given). null on timeout. */
  async get(timeoutMs) {
    if (this._items.length) return this._items.shift();
    return new Promise((resolve) => {
      let done = false;
      const timer = timeoutMs != null
        ? setTimeout(() => {
            if (done) return;
            done = true;
            const idx = this._waiters.indexOf(waiter);
            if (idx >= 0) this._waiters.splice(idx, 1);
            resolve(null);
          }, timeoutMs)
        : null;
      const waiter = (item) => {
        if (done) return;
        done = true;
        if (timer) clearTimeout(timer);
        resolve(item);
      };
      this._waiters.push(waiter);
    });
  }

  clear() {
    this._items.length = 0;
  }
}
