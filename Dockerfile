FROM elixir:1.19-otp-28 AS hex
WORKDIR /app
RUN mix local.hex --force && mix local.rebar --force
COPY mix.exs mix.lock ./
COPY config config

FROM hex AS verify
ENV MIX_ENV=test
RUN mix deps.get --only test && mix deps.compile
COPY .formatter.exs ./
COPY lib lib
COPY priv priv
COPY test test
CMD ["mix", "test", "--cover"]

FROM hex AS release
ENV MIX_ENV=prod
RUN mix deps.get --only prod && mix deps.compile
COPY lib lib
COPY priv priv
RUN install -d priv/static/vendor && \
    cp deps/phoenix/priv/static/phoenix.min.js priv/static/vendor/phoenix.js && \
    cp deps/phoenix_live_view/priv/static/phoenix_live_view.min.js priv/static/vendor/live-view.js && \
    mix compile --warnings-as-errors && mix release

FROM debian:trixie-slim AS runtime
ENV LANG=C.UTF-8
RUN apt-get update && apt-get install -y --no-install-recommends libssl3t64 libstdc++6 libncurses6 ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --user-group --create-home caption
WORKDIR /app
COPY --from=release --chown=caption:caption /app/_build/prod/rel/caption_relay ./
USER caption
EXPOSE 4000
CMD ["sh", "-ec", "bin/caption_relay eval 'CaptionRelay.Setup.bootstrap()'; PHX_SERVER=true exec bin/caption_relay start"]
