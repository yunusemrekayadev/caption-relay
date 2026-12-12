const csrf = document.querySelector('meta[name="csrf-token"]').content;

const RelayControls = {
  mounted() {
    this.size = this.el.querySelector('[data-type-size]');
    this.copy = this.el.querySelector('[data-copy-link]');
    this.stage = this.el.querySelector('.caption-stage');
    this.copyStatus = this.el.querySelector('[data-copy-status]');
    this.large = false;
    try { this.large = localStorage.getItem('caption-relay-large') === 'true'; } catch {}
    this.sync();
    this.size?.addEventListener('click', this.toggleSize = () => {
      this.large = !this.large;
      this.sync();
      try { localStorage.setItem('caption-relay-large', String(this.large)); } catch {}
    });
    this.copy?.addEventListener('click', this.copyLink = async () => {
      try {
        await navigator.clipboard.writeText(new URL(location.pathname, location.origin).href);
        this.copyStatus.textContent = this.copy.dataset.copied;
      } catch {
        this.copyStatus.textContent = this.copy.dataset.failed;
      }
    });
  },

  updated() { this.sync(); },

  destroyed() {
    if (this.toggleSize) this.size.removeEventListener('click', this.toggleSize);
    if (this.copyLink) this.copy.removeEventListener('click', this.copyLink);
  },

  sync() {
    this.stage?.classList.toggle('large-caption', this.large);
    this.size?.setAttribute('aria-pressed', String(this.large));
  },
};

const liveSocket = new LiveView.LiveSocket('/live', Phoenix.Socket, {
  params: { _csrf_token: csrf },
  hooks: { RelayControls },
});
liveSocket.connect();
