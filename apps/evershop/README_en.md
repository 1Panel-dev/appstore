## Introduction

EverShop is a modern, open-source eCommerce platform built with Node.js, TypeScript, React, and GraphQL. Its modular architecture and server-side rendered React frontend provide an extensible admin panel and a themeable storefront, so developers can add features and customize the shopping experience without modifying core code. PostgreSQL 13 or higher is required.

## Features

- Catalog: products, categories, attributes, collections, product search, and recommendations
- Cart & checkout: shopping cart, multi-country shipping zones and methods, package/parcel packing, payment method registration, with built-in Stripe, PayPal, and Cash on Delivery modules
- Order fulfillment: order management, multi-shipment fulfillment, carriers and labels, and payment/shipment status tracking
- Customers & promotions: customer accounts and addresses, JWT authentication, coupon codes, discount rules, and landing pages
- Content & page builder: CMS custom pages, file storage, visual widget editing, blog posts, categories, tags, and comments
- Store configuration: tax classes and calculation, database-backed store settings, metafields, sitemap, URL redirects, and rate limiting
- Developer experience: extensible React admin panel, GraphQL API, theme system, and modular extensions
- Multilingual support: runtime translation catalogs supporting Chinese and other languages

## Configuration and Usage

> Configuration is read at container startup. Restart the container after editing configuration files; after installing or updating a theme or extension, also run `cd /app && npm run build` inside the container to rebuild the application assets before restarting. In production mode, a missing `dist/` directory in a theme or extension causes startup to fail.

The following directories under the application installation directory are mounted into the container, so host files can be edited directly:

| Host path | Container path | Description |
| --- | --- | --- |
| `app/config` | `/app/config` | Configuration files |
| `app/extensions` | `/app/extensions` | Extensions |
| `app/media` | `/app/media` | Local uploaded file storage |
| `app/public` | `/app/public` | Public static files and sitemap |
| `app/themes` | `/app/themes` | Themes |
| `app/translations` | `/app/translations` | Translation catalogs |

### Installing a theme

> As long as a theme or extension is installed or enabled, you must run `cd /app && npm run build` inside the container and restart it after recreating the container.

You can download themes from [Themes — EverShop Marketplace](https://marketplace.evershop.io/themes).

The activation command is the recommended way to install a theme. It installs widgets and placements from `theme.json` (theme manifest, which must contain `widgets` and `placements` arrays) and writes the theme name to `app/config/default.json` on the host (`/app/config/default.json` inside the container, the default configuration file). It does not run the application build itself, so follow it with `cd /app && npm run build` to compile the theme's pages and components into the build output `/app/.evershop/build`.

1. Place the theme under `app/themes/<theme-name>/`, with `theme.json` and a prebuilt `dist/` (compiled output) directory at the theme root (`dist/` is required in production mode).
2. Run activation followed by the build inside the container under `/app`; `--yes` skips the post-activation build prompt:

   ```bash
   cd /app && npm run theme:active -- <theme-name> --yes && npm run build
   ```

   Or run it from the host directly:

   ```bash
   docker exec -it <container-name> sh -c "cd /app && npm run theme:active -- <theme-name> --yes && npm run build"
   ```

3. If the theme only contains source files, compile it first with the theme's own build command to generate `dist/` inside the theme directory, or startup will fail in production mode.
4. Restart the container for the configuration and build output to take effect.

Common theme commands (all run under `/app` inside the container):

| Command | Description |
| --- | --- |
| `npm run theme:active -- <theme-name> --yes && npm run build` | Activate the theme, install its content, and build application assets (recommended) |
| `npm run theme:active -- <theme-name> --dry-run` | Preview content installation changes without writing |
| `npm run theme:active -- <theme-name> --content-only --yes` | Install theme content without switching the active theme |
| `npm run theme:create` | Interactively create a new theme skeleton |
| `npm run build` | Build frontend, extension, and theme assets, updating `/app/.evershop/build` |
| `npx evershop theme:status [theme-name]` | Show installed theme content and active theme; preview manifest diff when a name is given |
| `npx evershop theme:uninstall <theme-name> --yes` | Remove a theme's content (widgets, placements, etc.) |
| `npx evershop theme:export-content <theme-name> <version>` | Export current theme content into `theme.json` |

### Installing an extension

> As long as a theme or extension is installed or enabled, you must run `cd /app && npm run build` inside the container and restart it after recreating the container.

You can download extensions from [Extensions — EverShop Marketplace](https://marketplace.evershop.io/extensions); self-hosted extensions are downloaded as `.tgz` packages from your orders (always the latest version), and official npm packages (such as `@evershop/product_review`) are also available. Extensions have no command equivalent to `theme:active`: install them by placing the files, registering the configuration, building, and restarting.

1. Extract the extension package into `app/extensions/<extension-name>/` (`--strip-components=1` removes the top-level `package/` directory):

   ```bash
   mkdir -p app/extensions/<extension-name>
   tar -xzf <extension-package>.tgz -C app/extensions/<extension-name> --strip-components=1
   ```

   Verify that the extracted directory contains a prebuilt `dist/` (compiled output) directory, which is required in production mode. If it only contains `src/`, compile the extension first (for example with `npm run compile`) to generate `dist/`, or startup will fail.

2. Enable the extension in `system.extensions` of `app/config/default.json`, where `resolve` is relative to `/app` inside the container and a smaller `priority` means higher priority:

   ```json
   {
     "system": {
       "extensions": [
         {
           "name": "<extension-name>",
           "resolve": "extensions/<extension-name>",
           "enabled": true,
           "priority": 10
         }
       ]
     }
   }
   ```

   Append additional extensions to the same array, and do not prefix `resolve` with `/app/`. If you install an official npm package under `/app/node_modules` inside the container instead, use `"resolve": "node_modules/@evershop/<package-name>"`; such packages are lost when the container is recreated.

3. Run the build under `/app` inside the container to compile the extension's pages and components into the build output:

   ```bash
   cd /app && npm run build
   ```

   Or run it from the host directly:

   ```bash
   docker exec -it <container-name> sh -c "cd /app && npm run build"
   ```

4. Restart the container for the configuration and build output to take effect.

   Some extensions require environment variables (for example, Resend Email needs `RESEND_API_KEY`); inject them via `environment` in `docker-compose.yml` and restart. Because `/app/.evershop/build` is not mounted, extension admin and storefront UI reverts to the default build after the container is recreated and requires another `npm run build`. Extension files and configuration persist through the mounted `app/extensions` and `app/config` directories, and server-side behavior (migrations, routes, subscribers) continues to load normally.
