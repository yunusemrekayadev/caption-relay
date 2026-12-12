# Caption Relay

Live, human-written captions for community events. Attendees follow the feed in English or Turkish. Signed-in operators publish captions and transfer control without interrupting the transcript.

![English audience view showing the current caption and recent transcript](docs/screenshots/audience-en.png)

[Turkish mobile view](docs/screenshots/audience-tr.png) · [Operator console](docs/screenshots/operator-en.png)

## Features

- Public, responsive audience views with keyboard navigation, a live region, adjustable caption size and a shareable link.
- Separate English and Turkish caption tracks. The language switch changes both the interface and the published track.
- An operator console with a caption editor, transcript preview, and authenticated broadcast controls.
- A targeted handoff offer that expires after five minutes. The current operator can keep publishing until the other operator accepts.
- A recent window of 120 captions per track and a plain-text download of the complete track.
- Fictional captions for both languages in demo mode. The project provisions one event and two installation-level operator accounts.

## Technology

| Technology | Reason |
| --- | --- |
| Elixir and OTP | Supervise the HTTP endpoint, PubSub, database pool and sign-in throttling. |
| Phoenix LiveView and Bandit | Render the audience and operator UI on the server and deliver updates with WebSockets. |
| PostgreSQL and Ecto | Serialize control changes and caption sequence allocation, enforce unique request IDs, and preserve the transcript across restarts. |
| ExUnit and Playwright | Check database concurrency, authorization, live updates and a real browser reconnect. |
| Docker Compose and GitHub Actions | Run a reproducible release and database, then verify and package it for each branch. |

## Architecture

```mermaid
flowchart LR
    Audience["Audience browser"] <-->|"LiveView WebSocket"| Live["Phoenix LiveView"]
    Operator["Operator browser"] <-->|"LiveView WebSocket"| Live
    Live --> Auth["Operator sessions"]
    Live --> Desk["Caption and handoff logic"]
    Auth --> Database[("PostgreSQL")]
    Desk --> Database
    Desk -->|"Notify after commit"| PubSub["Phoenix PubSub"]
    PubSub -->|"Refresh current view"| Live
```

A row lock serializes all writes for the event. A caption and its track counter commit together. Retrying the same request with the original payload returns the existing caption. A request ID reused with different fields is rejected. Ownership changes also use a revision check so stale buttons cannot overwrite a more recent handoff.

A connected LiveView subscribes before reading its first snapshot. PubSub signals that data changed, then the view reloads the ordered window from PostgreSQL. Mounting on reconnect reads the same durable window. Connected views also reconcile every 12 seconds to recover a missed notification. Captions beyond the recent window remain in the downloadable transcript.

## Database

```mermaid
erDiagram
    ROOMS ||--o{ CAPTIONS : contains
    ROOMS {
        bigint id PK
        string slug UK
        datetime started_at
        string owner
        string handoff_to
        datetime handoff_until
        int revision
        bigint next_en
        bigint next_tr
    }
    CAPTIONS {
        bigint id PK
        bigint room_id FK
        string language
        bigint sequence
        uuid request_id
        string actor
        string speaker
        text body
        datetime published_at
    }
    OPERATOR_SESSIONS {
        binary digest PK
        string operator
        datetime expires_at
    }
```

The [Ecto migration](priv/repo/migrations/20261212000000_create_relay.exs) enforces unique keys on `(room_id, language, sequence)` and `(room_id, request_id)`. PostgreSQL stores the digest of each random session token. Session cookies are encrypted and HTTP-only, and sessions expire after eight hours. The app revalidates sessions for operator actions and protects form requests with CSRF tokens.

## Run locally

1. Install Docker with Compose v2 and clone the repository.
2. Copy `.env.example` to `.env`. Set a strong database password, generate a release secret of at least 64 characters, and set distinct passwords of 16–128 bytes for Aylin and Emre. For example, `openssl rand -hex 48` generates a release secret. Set `RELAY_DEMO=true` to seed the fictional event on first startup.
3. Start PostgreSQL and the Phoenix release. Startup runs the migration and provisions the event.

   ```sh
   docker compose up --build -d --wait
   ```

4. Open the [English audience](http://127.0.0.1:4207/en), [Turkish audience](http://127.0.0.1:4207/tr), or [operator console](http://127.0.0.1:4207/en/operator). Sign in with `aylin` or `emre` and the corresponding password in `.env`. Use separate browser profiles to try a handoff.

The default port binds to loopback. A persistent installation can put the release behind a TLS reverse proxy with WebSocket upgrades, set `RELAY_HOST` and `RELAY_PUBLIC_PORT` to the public origin, enable `RELAY_HTTPS`, and back up the PostgreSQL volume. The app uses manual text entry in each language. Put translation and speech recognition upstream if those services are required.

## Test locally

```sh
docker compose --profile verify run --rm --build verify
npm ci
npx playwright install chromium
npm run test:e2e
npm run screenshots
```

ExUnit uses a separate PostgreSQL database and enforces 65% line coverage. Browser tests use the running demo release and cover publishing, a deliberate WebSocket interruption, handoff, chronological export, sign-in and sign-out, mobile layout and automated accessibility. Start the demo before running the browser tests or taking screenshots.

GitHub Actions builds and tests `main`, `dev` and `test`. Successful runs publish a runtime image and coverage report and record verification in the corresponding GitHub Environment. Hosting is external to the workflow.

## Project structure

```text
config/                  Compile-time and runtime configuration
lib/caption_relay/       Caption rules, persistence, setup and operator sessions
lib/caption_relay_web/   Router, LiveView, controllers and bilingual UI
priv/repo/migrations/    Database schema
priv/static/             Client controls, typography and event image
test/                   ExUnit and PostgreSQL integration tests
tests/browser/          Playwright tests
docs/screenshots/       Desktop and mobile previews
.github/workflows/      Branch verification and environment records
```

## Portfolio focus

Caption Relay demonstrates idempotent writes, transactional leadership transfer, and reconnect recovery in an event-driven UI. It also demonstrates how to exercise two operators and an audience browser against a real PostgreSQL-backed release.

## Future improvements

Add event provisioning, persistent handoff history, SSO for operator accounts, and WebVTT export.

## Visual asset

The [auditorium image](priv/static/media/assembly.webp) was created with the built-in ImageGen tool and saved as an optimized WebP. DM Sans is self-hosted under the [SIL Open Font License](priv/static/media/DM-Sans-LICENSE.txt).

<details>
<summary>Image generation prompt</summary>

Create a premium photorealistic editorial photograph for a captioning dashboard for an invented design community event, Design Assembly. Wide horizontal backstage documentary photograph of a contemporary auditorium, a lone speaker in silhouette to the right and a seated audience as a dark foreground, saturated violet stage wash and a single soft white-lavender spotlight breaking through haze, subtle mauve gradients, deep ink blacks. Cinematic telephoto view from the rear of the venue, realistic people and architecture, restrained, high contrast, cool-toned print editorial. The composition must remain legible as a small rectangular card. No text, no logos, no watermarks, no legible signage.

</details>

## License

[MIT](LICENSE)
