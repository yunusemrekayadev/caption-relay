defmodule CaptionRelay.CueTest do
  use ExUnit.Case, async: true
  alias CaptionRelay.Cue

  test "trims valid caption fields and preserves multiline Unicode text" do
    request = Ecto.UUID.generate()

    params = %{
      "body" => "  İyi akşamlar!\nHoş geldiniz.  ",
      "speaker" => " Aylin ",
      "request_id" => request
    }

    assert {:ok,
            %{
              speaker: "Aylin",
              body: "İyi akşamlar!\nHoş geldiniz.",
              request_id: ^request,
              language: "tr"
            }} =
             Cue.parse(params, "tr")
  end

  test "rejects malformed requests, unsupported languages, and out-of-bounds text" do
    params = %{"body" => "Caption", "speaker" => "Aylin", "request_id" => Ecto.UUID.generate()}
    assert {:error, :invalid_caption} = Cue.parse(params, "de")
    assert {:error, :invalid_caption} = Cue.parse(nil, "tr")

    for {key, invalid} <- [
          {"body", " "},
          {"body", "abc\0def"},
          {"body", String.duplicate("é", 321)},
          {"speaker", String.duplicate("a", 49)},
          {"speaker", 3},
          {"request_id", "bad"}
        ] do
      assert {:error, :invalid_caption} = Cue.parse(Map.put(params, key, invalid), "en")
    end
  end
end
