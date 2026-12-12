defmodule CaptionRelayWeb.SessionHTML do
  use Phoenix.Component
  import CaptionRelayWeb.Components
  alias CaptionRelayWeb.Locale

  def new(assigns) do
    ~H"""
    <.header locale={@locale} page={:sign_in} />
    <main id="main" tabindex="-1" class="shell login-main">
      <section class="login-card">
        <img src="/media/assembly.webp" alt="" width="1152" height="648" />
        <div class="login-copy">
          <h1>{Locale.text(@locale, :show_sign_in)}</h1>
          <p>{Locale.text(@locale, :sign_intro)}</p>
          <p :if={@error} class="message error" role="alert">{Locale.text(@locale, @error)}</p>
          <form action={"/#{@locale}/sign-in"} method="post" class="fields">
            <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
            <label for="username">{Locale.text(@locale, :username)}</label>
            <input id="username" name="username" autocomplete="username" maxlength="40" required />
            <label for="password">{Locale.text(@locale, :password)}</label>
            <input
              id="password"
              name="password"
              type="password"
              autocomplete="current-password"
              maxlength="128"
              required
            />
            <button class="button accent login-button" type="submit">{Locale.text(@locale, :sign_in)}
            <.icon name={:arrow} /></button>
          </form>
        </div>
      </section>
    </main>
    <.footer locale={@locale} />
    """
  end
end
