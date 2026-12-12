defmodule CaptionRelayWeb.Components do
  use Phoenix.Component
  alias CaptionRelayWeb.Locale

  attr :locale, :string, required: true
  attr :page, :atom, required: true
  attr :operator, :string, default: nil

  def header(assigns) do
    suffix = %{audience: "", operator: "/operator", sign_in: "/sign-in"}[assigns.page]
    assigns = assign(assigns, alternate: Locale.alternate(assigns.locale), suffix: suffix)

    ~H"""
    <a class="skip-link" href="#main">{Locale.text(@locale, :skip)}</a>
    <header class="header">
      <div class="shell header-inner">
        <a class="brand" href={"/#{@locale}"}>
          <img src="/media/relay.svg" width="39" height="39" alt="" />
          <span>Caption Relay</span>
        </a>
        <nav aria-label={Locale.text(@locale, :about)} class="primary-nav">
          <a href={"/#{@locale}"} aria-current={if @page == :audience, do: "page"}>{Locale.text(
            @locale,
            :audience
          )}</a>
          <a href={"/#{@locale}/operator"} aria-current={if @page != :audience, do: "page"}>{Locale.text(
            @locale,
            :console
          )}</a>
        </nav>
        <div class="header-actions">
          <a
            class="button language"
            href={"/#{@alternate}#{@suffix}"}
            lang={@alternate}
            aria-label={String.upcase(@alternate) <> " · " <> Locale.language(@alternate)}
          >
            <.icon name={:globe} /> {String.upcase(@alternate)}
          </a>
          <form :if={@operator} action={"/#{@locale}/sign-out"} method="post">
            <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
            <button class="button">{Locale.text(@locale, :sign_out)}</button>
          </form>
        </div>
      </div>
    </header>
    """
  end

  attr :name, :atom, required: true

  def icon(assigns) do
    ~H"""
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="1.7"
      stroke-linecap="round"
      stroke-linejoin="round"
      aria-hidden="true"
    >
      <%= case @name do %>
        <% :globe -> %>
          <circle cx="12" cy="12" r="9" /><path d="M3 12h18M12 3c5 5 5 13 0 18m0-18c-5 5-5 13 0 18" />
        <% :caption -> %>
          <rect x="3" y="5" width="18" height="14" rx="3" /><path d="M10 10H8a2 2 0 0 0 0 4h2m7-4h-2a2 2 0 0 0 0 4h2" />
        <% :download -> %>
          <path d="M12 3v11m-4-4 4 4 4-4M4 16v4h16v-4" />
        <% :link -> %>
          <path d="M8 13a4 4 0 0 0 6 1l4-4a4 4 0 0 0-6-6l-2 2m6 5a4 4 0 0 0-6-1l-4 4a4 4 0 0 0 6 6l2-2" />
        <% :arrow -> %>
          <path d="M4 12h15m-6-6 6 6-6 6" />
        <% :handoff -> %>
          <path d="M4 7h15m-4-4 4 4-4 4m5 6H5m4-4-4 4 4 4" />
        <% :activity -> %>
          <path d="M3 12h4l3-7 4 14 3-7h4" />
      <% end %>
    </svg>
    """
  end

  attr :locale, :string, required: true

  def footer(assigns) do
    ~H"""
    <footer class="shell footer">
      <span>Caption Relay</span>
      <span>{Locale.text(@locale, :manual)}</span>
    </footer>
    """
  end
end
