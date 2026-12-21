# Still website

The landing page and setup guide for [still.visvesh.dev](https://still.visvesh.dev) use Cloudflare Workers Static Assets. The Worker name is `still-docs`. No application server, database or runtime secrets are needed.

## Local preview

From the repository root, use Node.js 24 and npm.

```sh
cd apps/docs
npm ci
npm run check
npm run preview
```

Open the URL printed by Wrangler. The check builds the static files, checks local links and runs a deployment dry run. Edit [the landing page](public/index.html), [the guide](public/docs/index.html) or [the stylesheet](public/style.css), then rebuild.

The [build script](scripts/build.mjs) copies the public files, [native screenshots](../../.github/assets) and [OpenBot notices](../../ThirdParty/OpenBot) to `out/`. Run it inside a full checkout. To refresh the images, run `./scripts/screenshots.sh` on a Mac from the repository root, inspect the results and commit them.

## Connect in Cloudflare

In Workers & Pages, create a Worker from the GitHub repository `visveshkhanna/Still`. Use the account that manages the `visvesh.dev` zone. Select a Workers project with Git integration.

| Setting | Value |
| --- | --- |
| Worker name | `still-docs` |
| Production branch | `main` |
| Root directory | `apps/docs` |
| Build command | `npm ci && npm run build` |
| Deploy command | `npx wrangler deploy` |
| Node version | `NODE_VERSION=24` |
| Custom domain | `still.visvesh.dev` |

The [Wrangler configuration](wrangler.jsonc) declares the custom domain, asset directory and 404 behavior. Leave build path filters unset so changes to shared screenshots and notices also trigger builds. The Cloudflare connection needs permission to manage Workers and the custom domain. Check for any existing service using this hostname before the first deployment.

After deployment, open the [home page](https://still.visvesh.dev/) and [guide](https://still.visvesh.dev/docs/). Check the gallery buttons, the GitHub link and a missing path. For a manual deployment from an authenticated local checkout, run `npm run build && npm run deploy` in this folder.

## Animated previews

The gallery loads one silent H.264 clip at a time, pauses offscreen and starts on a still image when Reduce Motion is enabled. The Story Reel preview uses the four-second cast intro and two seconds from each story. The other clips play the complete 16-second loop.

To refresh them on macOS, install FFmpeg with libx264 and run `./scripts/videos.sh` from the repository root. This renders SwiftUI scenes at 1280 × 720 and 24 fps and exports the grain texture separately. Commit the files in `apps/docs/public/videos/`. Cloudflare uses those files directly without Xcode or FFmpeg.
