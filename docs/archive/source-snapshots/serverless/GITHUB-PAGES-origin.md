# Publish the architecture diagram to GitHub Pages

The diagram is a self-contained static page. GitHub Pages can publish it directly
from `docs/architecture/`; there is no need to build the application or deploy
the backend.

## 1. Add the publishing workflow

Create `.github/workflows/architecture-pages.yml` with this content:

```yaml
name: Publish architecture diagram

on:
  push:
    branches:
      - main
    paths:
      - "docs/architecture/**"
      - ".github/workflows/architecture-pages.yml"
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: architecture-pages
  cancel-in-progress: true

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Check out repository
        uses: actions/checkout@v7

      - name: Configure GitHub Pages
        uses: actions/configure-pages@v5

      - name: Upload architecture site
        uses: actions/upload-pages-artifact@v3
        with:
          path: docs/architecture

  deploy:
    needs: build
    runs-on: ubuntu-latest
    permissions:
      pages: write
      id-token: write
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - name: Deploy to GitHub Pages
        id: deployment
        uses: actions/deploy-pages@v4
```

The artifact publishes the contents of `docs/architecture` at the site root. This
makes `index.html` the home page and includes the `icons/` directory.

## 2. Enable GitHub Pages

In GitHub, open the repository and go to **Settings → Pages**. Under **Build and
deployment**, select **GitHub Actions** as the source. Do not select **Deploy
from a branch**; this workflow publishes the artifact.

## 3. Publish

Commit and push the workflow to `main` along with the version of the diagram
you want to publish. You can also start a manual run from **Actions → Publish
architecture diagram → Run workflow**.

When the `deploy` job succeeds, GitHub displays the URL in the workflow
summary and under **Settings → Pages**. A project site URL has this form:

```text
https://<user-or-organization>.github.io/<repository-name>/
```

The page is served from `index.html`. Do not use a GitHub link ending in
`/blob/...`; that displays the source code.

## Use a custom domain (optional)

A dedicated subdomain is preferred, for example `architecture.bflow-studio.com`.
Do not configure `api.bflow-studio.com`; that name identifies the backend.

1. Under **Settings → Pages → Custom domain**, enter `architecture.bflow-studio.com` and save.
2. In the DNS zone for `bflow-studio.com`, create the record GitHub Pages specifies. A
   subdomain usually uses a `CNAME` record named `architecture` and pointing to
   `<user-or-organization>.github.io`. If you use Cloudflare, leave the proxy
   disabled (**DNS only**) while verifying the domain and HTTPS.
3. Add `docs/architecture/CNAME` with a single line:

   ```text
   architecture.bflow-studio.com
   ```

4. Push the changes to `main`. Under **Settings → Pages**, confirm that the domain
   is verified, then enable **Enforce HTTPS** when available.

DNS propagation and certificate issuance can take time. Use the destination
shown by GitHub for the repository and do not change the API's A or CNAME record.

## Updates and troubleshooting

- Changes to `docs/architecture/**` pushed to `main` automatically run the workflow.
- If the URL returns 404, confirm that **Settings → Pages** uses **GitHub
  Actions**, the workflow succeeded, and the URL includes the repository name
  for a project site.
- If the workflow does not run, confirm that it was pushed to `main` and that
  the changed paths match the `paths` filter.
- If the diagram icons do not load, confirm that `docs/architecture/icons/` was
  included in the artifact. `index.html` is designed to work without external
  dependencies.
- For a custom domain, check its DNS status and the domain shown under
  **Settings → Pages** before running the workflow again.
