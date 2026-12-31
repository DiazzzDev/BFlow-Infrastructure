# Arquitectura serverless de BFlow

[`index.html`](index.html) es la copia web interactiva del diagrama, adaptada
al código actual de `bflow-serverless`. Conserva tema claro/oscuro, español e
inglés, tooltips accesibles y los SVG de arquitectura copiados en `icons/`.

El diagrama distingue tres estados:

- Verde: implementación presente en este repositorio; no implica que esté
  desplegada ni validada en AWS.
- Ámbar: pendiente, propuesta o sin paridad serverless.
- Gris: servicio existente o compartido durante la convivencia.

El acceso a Legal es público y Contacto requiere JWT, siguiendo el monolito.
Polar entra por Function URL; Wompi fue retirado del alcance. Las cinco rutas
de suscripción y sus jobs tienen paridad local; SQS, SES, FCM y Polar reales
siguen sin verificar. Recibos/OCR y Gmail aún no están completos en serverless.
Todas las schedules de Terraform permanecen deshabilitadas hasta el cutover.
Supabase se comparte y Flyway permanece en el monolito mientras ambos servicios
convivan.

## Publicación

El workflow [architecture-pages.yml](../../.github/workflows/architecture-pages.yml)
publica esta carpeta como GitHub Pages cuando cambia en `main`. Habilita
**Settings → Pages → Build and deployment → GitHub Actions** en el repositorio.
La guía para dominio propio está en [`GITHUB-PAGES.md`](GITHUB-PAGES.md).

Este sitio es estático y no contiene secretos, datos de stage ni identificadores
de cuentas. Antes de cada publicación, actualiza estados y conexiones para que
coincidan con el código y Terraform que se publican.

## Créditos de recursos copiados

La carpeta `icons/` conserva los SVG del sitio de arquitectura del monolito
para mantener sus recursos disponibles para esta copia web. Los SVG de
AWS Architecture Icons se atribuyen a AWS (paquete Q3 2026); los logotipos de
GitHub y Cloudflare siguen sus respectivas guías de marca:
[AWS Architecture Icons](https://aws.amazon.com/architecture/icons/),
[GitHub brand](https://brand.github.com/foundations/logo) y
[Cloudflare logo](https://www.cloudflare.com/logo/).
