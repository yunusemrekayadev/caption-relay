defmodule CaptionRelay.Cue do
  @max_body 320

  def max_body, do: @max_body

  def parse(%{"request_id" => id, "body" => body, "speaker" => speaker}, language)
      when language in ["en", "tr"] do
    with {:ok, request_id} <- Ecto.UUID.cast(id),
         {:ok, body} <- field(body, @max_body),
         {:ok, speaker} <- field(speaker, 48) do
      {:ok, %{request_id: request_id, body: body, speaker: speaker, language: language}}
    else
      _ -> {:error, :invalid_caption}
    end
  end

  def parse(_, _), do: {:error, :invalid_caption}

  defp field(value, limit) when is_binary(value) and byte_size(value) <= limit * 4 do
    if String.valid?(value) do
      text = String.trim(value)

      # PostgreSQL measures Unicode code points in its schema length constraints.
      if text != "" and not String.contains?(text, <<0>>) and
           length(String.codepoints(text)) <= limit,
         do: {:ok, text},
         else: :error
    else
      :error
    end
  end

  defp field(_, _), do: :error
end
