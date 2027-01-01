# BFlow Serverless architecture

`index.html` is the interactive web copy of the diagram, adapted to the
current `bflow-serverless` code. It provides light and dark themes, accessible
tooltips, and the architecture SVGs copied into `icons/`.

The diagram distinguishes three states:

- Green: implementation exists in this repository; this does not mean it is
  deployed or verified in AWS.
- Amber: pending, proposed, or not at Serverless parity.
- Gray: an existing or shared service during coexistence.

Legal access is public, while Contact requires a JWT, matching the monolith.
Polar uses a Function URL; Wompi has been removed from scope. The five
subscription routes and their jobs have local parity; real SQS, SES, and Polar
integrations remain unverified. Receipts/OCR and Gmail are not complete in
Serverless yet. All Terraform schedules remain disabled until cutover. Supabase
is shared, and Flyway remains in the monolith while both services coexist.

## Publishing

The [architecture-pages.yml](../../.github/workflows/architecture-pages.yml)
workflow publishes this directory to GitHub Pages when it changes on `main`.
Enable **Settings → Pages → Build and deployment → GitHub Actions** in the
repository. See [GITHUB-PAGES.md](GITHUB-PAGES.md) for custom-domain setup.

This is a static site and contains no secrets, staging data, or account IDs.
Before each publication, update statuses and connections to match the code and
Terraform being published.

## Credits for copied assets

The `icons/` directory keeps SVGs from the monolith architecture site so they
remain available to this web copy. AWS Architecture Icons SVGs are attributed to
AWS (Q3 2026 package); the GitHub and Cloudflare logos follow their respective
brand guidelines:
[AWS Architecture Icons](https://aws.amazon.com/architecture/icons/),
[GitHub brand](https://brand.github.com/foundations/logo), and
[Cloudflare logo](https://www.cloudflare.com/logo/).
