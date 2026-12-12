defmodule CaptionRelayWeb.Locale do
  @phrases %{
    skip: {"Skip to content", "İçeriğe geç"},
    audience: {"Audience view", "İzleyici ekranı"},
    console: {"Operator console", "Operatör konsolu"},
    about: {"Event", "Etkinlik"},
    event_title: {"Design Assembly", "Design Assembly"},
    event_subtitle: {"Building spaces for everyone", "Herkes için alanlar tasarlamak"},
    demo: {"Demo event", "Demo etkinliği"},
    live_event: {"Live event", "Canlı etkinlik"},
    live_captions: {"Live captions", "Canlı altyazı"},
    connected: {"Connected", "Bağlı"},
    reconnecting: {"Reconnecting", "Yeniden bağlanıyor"},
    latest: {"Current caption", "Güncel altyazı"},
    transcript: {"Recent transcript", "Son altyazılar"},
    no_cues: {"Waiting for the first caption…", "İlk altyazı bekleniyor…"},
    download: {"Download transcript", "Altyazı dökümünü indir"},
    manual: {"Human-written captions", "Operatör tarafından yazılan altyazılar"},
    adjust: {"Increase text size", "Yazı boyutunu büyüt"},
    copy: {"Copy link", "Bağlantıyı kopyala"},
    copied: {"Link copied.", "Bağlantı kopyalandı."},
    copy_failed:
      {"Copy the page address from your browser.", "Sayfa adresini tarayıcınızdan kopyalayın."},
    go_console: {"Open operator console", "Operatör konsolunu aç"},
    show_sign_in: {"Operator sign-in", "Operatör girişi"},
    sign_in: {"Sign in", "Giriş yap"},
    sign_out: {"Sign out", "Çıkış yap"},
    sign_intro:
      {"Sign in with your event operator account to publish captions and hand off the feed.",
       "Altyazı yayınlamak ve yayını devretmek için etkinlik operatörü hesabınızla giriş yapın."},
    username: {"Username", "Kullanıcı adı"},
    password: {"Password", "Parola"},
    bad_login:
      {"Check your username and password.", "Kullanıcı adınızı ve parolanızı kontrol edin."},
    limited:
      {"Too many sign-in attempts. Try again in a minute.",
       "Çok fazla giriş denemesi. Bir dakika sonra tekrar deneyin."},
    operator_label: {"Signed in as", "Giriş yapılan hesap"},
    console_intro:
      {"Publish captions for this language and coordinate with the other operator.",
       "Bu dilde altyazı yayınlayın ve diğer operatörle koordinasyon sağlayın."},
    composer: {"Write a caption", "Altyazı yaz"},
    body: {"Caption text", "Altyazı metni"},
    speaker: {"Speaker", "Konuşmacı"},
    speaker_hint: {"e.g. Sam Rivera", "Ör. Sam Rivera"},
    body_hint: {"Type what the audience should read…", "İzleyicilerin okuyacağı metni yazın…"},
    length_hint: {"Up to 320 characters.", "En fazla 320 karakter."},
    publish: {"Publish caption", "Altyazıyı yayınla"},
    published: {"Caption published.", "Altyazı yayınlandı."},
    floor: {"Broadcast control", "Yayın kontrolü"},
    current_operator: {"Current operator", "Yayın operatörü"},
    unattended: {"Unassigned", "Atanmamış"},
    claim: {"Take control", "Kontrolü al"},
    offer: {"Offer handoff", "Devir teklif et"},
    cancel: {"Cancel handoff", "Devri iptal et"},
    accept: {"Accept handoff", "Devri kabul et"},
    release: {"Release control", "Kontrolü bırak"},
    pending: {"Handoff offered to", "Devir teklif edilen operatör"},
    handoff_help:
      {"The current operator keeps publishing until the other operator accepts.",
       "Diğer operatör kabul edene kadar mevcut operatör yayına devam eder."},
    waiting:
      {"Take control or accept a handoff before publishing.",
       "Yayınlamadan önce kontrolü alın veya bir devir teklifini kabul edin."},
    control_saved: {"Broadcast control updated.", "Yayın kontrolü güncellendi."},
    invalid_caption:
      {"Enter a speaker and a caption of 1–320 characters.",
       "Bir konuşmacı ve 1–320 karakterlik altyazı girin."},
    forbidden:
      {"Only the authorized operator can do that.",
       "Bu işlemi yalnızca yetkili operatör yapabilir."},
    stale_control:
      {"Broadcast control changed. Review the new status and try again.",
       "Yayın kontrolü değişti. Durumu kontrol edip tekrar deneyin."},
    handoff_pending: {"A handoff is already pending.", "Zaten bekleyen bir devir teklifi var."},
    expired_handoff: {"The handoff offer expired.", "Devir teklifinin süresi doldu."},
    duplicate_conflict:
      {"This caption request was already used for different text.",
       "Bu altyazı isteği başka bir metin için zaten kullanıldı."},
    ack: {"Captions in", "Altyazı dili"},
    activity_label: {"Relay status", "Yayın durumu"}
  }

  def text(locale, key) do
    {english, turkish} = Map.fetch!(@phrases, key)
    if locale == "tr", do: turkish, else: english
  end

  def alternate("tr"), do: "en"
  def alternate("en"), do: "tr"
  def language("tr"), do: "Türkçe"
  def language("en"), do: "English"

  def operator(nil), do: nil
  def operator("aylin"), do: "Aylin"
  def operator("emre"), do: "Emre"

  def elapsed(cue, room) do
    seconds = max(0, DateTime.diff(cue.published_at, room.started_at))
    pad(div(seconds, 60)) <> ":" <> pad(rem(seconds, 60))
  end

  defp pad(number), do: number |> Integer.to_string() |> String.pad_leading(2, "0")
end
