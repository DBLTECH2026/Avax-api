<p align="center">
  <img src="public/image.png" width="220" alt="AVAX">
</p>

<h1 align="center">AVAX API</h1>

Backend REST de **AVAX**, una tienda de zapatillas/sneakers para el mercado peruano (precios en PEN). Construido con **Laravel 12** (PHP) y **Laravel Sanctum**.

Este repositorio es **solo el backend / API**: no renderiza vistas, no tiene interfaz visual. Su único trabajo es exponer datos y lógica de negocio en formato **JSON** sobre HTTP para que otra aplicación los consuma. En concreto:

- Gestiona la **base de datos** (productos, marcas, categorías, pedidos, usuarios, cupones, banners, configuración y secciones del home).
- Aplica la **lógica de negocio**: validaciones, cálculo de totales, descuento de stock con bloqueo de filas, autenticación por tokens, control de acceso al panel admin.
- Se **sincroniza con un proveedor externo** para mantener el catálogo actualizado.
- Expone todo bajo el prefijo `/api` para que el frontend lo consuma.

### Arquitectura — backend + frontend separados

AVAX está partido en dos proyectos independientes que se comunican por HTTP:

```
┌─────────────────────────┐         HTTP / JSON          ┌─────────────────────────┐
│        Avax-web         │  ───────────────────────────▶ │        Avax-api         │
│   (este NO es; Next.js) │   GET/POST  /api/...           │   (ESTE repo; Laravel)  │
│   tienda + panel CMS    │ ◀───────────────────────────  │   API REST + base datos │
│   http://localhost:3000 │        respuestas JSON        │  http://127.0.0.1:8000  │
└─────────────────────────┘                               └────────────┬────────────┘
                                                                        │ sincroniza
                                                                        ▼
                                                          API externa del proveedor
                                                          (ECOMMERCE_API_URL)
```

- **Avax-api** (este repositorio) → API + datos, sin interfaz.
- **Avax-web** → frontend en **Next.js** que dibuja la tienda y el panel de administración, y obtiene **todos** sus datos llamando a esta API.

Por eso, para que la aplicación completa funcione hay que tener **los dos proyectos corriendo a la vez** y correctamente conectados (ver [Conexión con el frontend](#conexión-con-el-frontend-avax-web)).

## Tecnologías

- **PHP** 8.2+
- **Laravel** 12
- **Laravel Sanctum** 4 — autenticación por tokens (personal access tokens)
- **SQLite** por defecto (configurable a MySQL/PostgreSQL)
- **Vite** para los assets

## Funcionalidades

- **Catálogo público** — listado de productos con filtros (marca, categoría, género, rango de precio, orden), destacados, populares, ofertas, detalle por slug, marcas y categorías.
- **Pedidos** — creación de pedido pública (permite compra como invitado; si llega un token Sanctum, el pedido se asocia al usuario). El descuento de stock se hace dentro de una transacción con bloqueo de filas (`lockForUpdate`) para evitar condiciones de carrera, a nivel de talla y de stock global. Métodos de pago: tarjeta, Yape, transferencia.
- **Autenticación** — registro/login de clientes y un flujo aparte para administradores del CMS (registro protegido con código de invitación de empresa).
- **Sincronización con proveedor externo** — `EcommerceSyncService` descarga el catálogo de una API externa de e-commerce, pagina los resultados, hace *upsert* de productos, marcas, categorías, tallas e imágenes, registra un *diff* por producto (precio, stock, nombre, imagen, estado), marca como inactivos los productos removidos y reporta el progreso por fases en un *job* de sincronización.
- **Panel administrativo (CMS)** — gestión de productos, banners, cupones, clientes, configuración de la tienda, estadísticas y edición del home por secciones (hero, destacados, nuevos, populares, promo, marcas, Instagram, testimonios).

## Endpoints principales

Todas las rutas viven bajo el prefijo `/api`.

### Autenticación — `/api/auth`
| Método | Ruta | Descripción |
|--------|------|-------------|
| POST | `/auth/register` | Registro de cliente |
| POST | `/auth/login` | Login de cliente |
| POST | `/auth/admin/register` | Registro de admin (requiere código de invitación) |
| POST | `/auth/admin/login` | Login de admin |
| POST | `/auth/logout` | Cerrar sesión (revoca el token actual) |
| GET | `/auth/me` | Usuario autenticado |

### Tienda — `/api/shop` (público)
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/shop/productos` | Listado con filtros y paginación |
| GET | `/shop/productos/destacados` | Productos destacados |
| GET | `/shop/productos/populares` | Productos populares |
| GET | `/shop/productos/ofertas` | Productos en oferta |
| GET | `/shop/productos/{slug}` | Detalle de producto |
| GET | `/shop/marcas` | Listado de marcas |
| GET | `/shop/categorias` | Listado de categorías |
| POST | `/shop/pedidos` | Crear pedido (invitado o autenticado) |
| GET | `/shop/pedidos` | Pedidos del usuario *(requiere sesión)* |
| GET | `/shop/pedidos/{numero}` | Detalle de pedido *(requiere sesión)* |

### Home público
| Método | Ruta | Descripción |
|--------|------|-------------|
| GET | `/home/secciones` | Secciones activas del home con datos reales |

### Administración — `/api/admin` (requiere `auth:sanctum`)
Productos (CRUD), sincronización (`/admin/sync/*`), estadísticas (`/admin/stats`), banners, clientes, cupones, configuración y CMS del home (`/admin/home/secciones`).

## Requisitos

- PHP 8.2 o superior
- Composer 2
- Node.js 18+ y npm

## Instalación

```bash
# 1. Instalar dependencias PHP
composer install

# 2. Crear el archivo de entorno
cp .env.example .env

# 3. Generar la APP_KEY
php artisan key:generate

# 4. Crear la base de datos SQLite (si usas SQLite)
touch database/database.sqlite

# 5. Ejecutar migraciones y seeders
php artisan migrate --seed

# 6. Instalar dependencias front y compilar assets
npm install
npm run build
```

> También puedes ejecutar `composer setup`, que encadena la mayoría de estos pasos.

## Variables de entorno relevantes

Además de la configuración estándar de Laravel:

| Variable | Descripción | Default |
|----------|-------------|---------|
| `DB_CONNECTION` | Motor de base de datos | `sqlite` |
| `ECOMMERCE_API_URL` | URL base de la API del proveedor para la sincronización | `https://api1.eless.com.pe/api/v1` |
| `AVAX_ADMIN_INVITE_CODE` | Código de invitación para registrar administradores | `AVAX2026` |
| `FRONTEND_URL` | Origen del frontend permitido por CORS (además de los `localhost` por defecto) | — |
| `SANCTUM_STATEFUL_DOMAINS` | Dominios que reciben sesión stateful de Sanctum | `localhost,127.0.0.1,...` |

## Desarrollo

```bash
# Servidor de desarrollo (sirve API, cola, logs y Vite en paralelo)
composer dev

# O sólo el servidor HTTP
php artisan serve
```

La API queda disponible en `http://127.0.0.1:8000`.

## Conexión con el frontend (Avax-web)

El frontend **Avax-web** (Next.js) no comparte código ni base de datos con este backend: se comunican únicamente por HTTP. Para que ambos se entiendan hay que configurar **dos extremos**.

### 1. En el frontend — a dónde apunta

Avax-web decide a qué API llamar con la variable `NEXT_PUBLIC_API_URL` (en su `.env`). Debe apuntar a este backend incluyendo el prefijo `/api`:

```env
# .env del proyecto Avax-web
NEXT_PUBLIC_API_URL=http://127.0.0.1:8000/api
```

Si no se define, Avax-web usa por defecto `http://127.0.0.1:8000/api`, que coincide con `php artisan serve`.

### 2. En el backend — quién puede llamar (CORS)

El navegador bloquea las llamadas entre orígenes distintos salvo que el backend lo autorice. La política de CORS (`config/cors.php`) ya permite los puertos típicos de Next.js en local:

- `http://localhost:3000`, `:3001`, `:3005`
- `http://127.0.0.1:3000`, `:3001`, `:3005`

Para cualquier otro origen (por ejemplo el dominio de producción), defínelo en el `.env` de **este** backend:

```env
# .env de Avax-api
FRONTEND_URL=https://tu-dominio-frontend.com
```

### 3. Autenticación entre ambos (Sanctum por token)

La autenticación es **por token Bearer**, no por cookies de sesión (`supports_credentials` está en `false`). El flujo es:

1. El frontend hace `POST /api/auth/login` (o `/auth/admin/login`).
2. El backend responde con un **token** Sanctum y los datos del usuario.
3. El frontend guarda ese token y lo envía en cada petición protegida en la cabecera:
   ```http
   Authorization: Bearer <token>
   ```
4. Las rutas bajo `auth:sanctum` (pedidos del usuario, todo `/api/admin/*`) validan ese token. Si falta o es inválido, el backend devuelve **401 JSON** (`{"message":"No autenticado."}`).

### Checklist de arranque conjunto

| Paso | Dónde | Comando / valor |
|------|-------|-----------------|
| 1 | Avax-api | `php artisan serve` → `http://127.0.0.1:8000` |
| 2 | Avax-web | `NEXT_PUBLIC_API_URL=http://127.0.0.1:8000/api` |
| 3 | Avax-web | `npm run dev` → `http://localhost:3000` |
| 4 | Avax-api | Verificar que el origen del front esté permitido en CORS (`FRONTEND_URL` si no es localhost) |

## Tests

```bash
composer test
# o
php artisan test
```

## Licencia

Software propietario de AVAX. Construido sobre el framework Laravel, de código abierto bajo licencia [MIT](https://opensource.org/licenses/MIT).
