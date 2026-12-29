# Ma Baba Cloth Store v2 — Admin Panel (`new-admin`)

This is the cross-platform **Admin Panel** for **Ma Baba Cloth Store**, built with **Flutter** from a single codebase. It runs on **Web (browser)**, **Android (mobile)**, and **Windows (desktop)**, and connects directly to the **Django REST Framework Backend** (`/api/admin/...`).

---

## Key Highlights for Clients

- **One App, Multiple Platforms:** Run the admin panel on Web, Android, and Windows from a single codebase — lowering development and maintenance costs.
- **Complete Store Control:** Manage revenue KPIs, products, inventory, orders, Delhivery shipments/waybills, refunds, customers, delivery/COD rules, and Redis cache from one unified dashboard.
- **Streamlined Product Listing:** Advanced product editor featuring a Category Wizard, Photo Studio (with automatic image compression), draft auto-save, **Owner Profit Desk**, and a **Storefront Live Preview** before publishing.
- **Modern, Comfortable UI:** Responsive admin shell, **Light / Dark Theme toggle**, skeleton loaders, pagination, and clean data tables.

---

## Feature Overview (Module by Module)

### 1. Secure Admin Authentication (`/login`, `/forgot-password`)
- Protected route guard (`AuthController`) restricting access to authorized admin accounts
- **Forgot Password** recovery flow

### 2. Dashboard (`/`)
- **KPI Grid:** Total products, orders, net paid revenue, variables count, customers, and low-stock alerts
- **Quick Actions Card:** One-click access to common admin tasks
- **Recent Orders Card:** Live snapshot of the latest orders with direct navigation to details

### 3. Product Management (`/products`)
- Full product CRUD (create, edit, delete, bulk delete)
- Rich **Product Form Dialog**:
  - **Category Wizard Step:** Guided 3-level category selection
  - **Photo Studio Step:** Automatic image compression and structured fashion media slots
  - **Basic Details, Pricing & Inventory, Description & Specs (Rich Text Toolbar), Shipping Dimensions, and Policies** sections
  - **Brand Modal:** Create/manage brands directly from the form
  - **Single Product Size Section** and multi-variant support
  - **Draft Auto-Save (`product_draft_codec`):** Prevents losing work-in-progress entries
  - **Owner Profit Desk:** Margin and profit calculation helper for store owners
  - **Storefront Live Preview:** Preview how the product will appear on the live website before publishing
- **Catalog Meta Cache** for faster form loading

### 4. Categories, Variables & Attributes
- **Categories (`/categories`):** Manage the category structure
- **Variables (`/variables`):** Manage product variations (such as Size, Color)
- **Attributes (`/attributes`):** Manage filter and specification attributes

### 5. Inventory Management (`/inventory`)
- Track and update stock quantities across products and variants from one screen

### 6. Order Management (`/orders` & `/orders/:id`)
- Order list, filtering, and detailed order view
- **Accept / Reject** orders and update order status
- Payment status management, internal notes, and COD handling
- **Delhivery Shipment Creation** and **Waybill Fetching**
- **Refund** recording
- **Order Invoice Modal:** View and share order invoices

### 7. Customer (User) Management (`/users` & `/users/:id`)
- Customer directory and detailed profile screen:
  - Personal information and profile banner
  - Account controls and status badges
  - Saved delivery addresses
  - Full order history

### 8. Delivery & COD Settings (`/delivery-settings`)
- Warehouse and return address configuration
- **Delhivery** environment (Staging / Live) and Mode of Transport (`MOT`)
- Shipping fee rules (flat fee, margin %, minimum fee, free delivery thresholds)
- Dispatch handling days, cutoff hour, and skip-Sundays toggle
- **COD** enable/disable, maximum order amount limit, and COD fee

### 9. Cache Management (`/cache`)
- Redis cache status, metrics, TTL settings, key stats, and activity logs
- Selective or full cache clearing in one click

---

## Upcoming / Preview UI Modules (Coming Soon)

The following screens are currently implemented as **UI previews with mock data** — live backend API integration is planned for a future phase:

| Screen | Current Status |
| --- | --- |
| **Coupons (`/coupons`)** | Preview table (backend API integration pending) |
| **Reviews (`/reviews`)** | Preview list (backend API integration pending) |
| **Banners (`/banners`)** | Preview table (backend API integration pending) |
| **Settings (`/settings`)** | UI hub — the *Shipping & Delivery Rules* card navigates directly to the live `/delivery-settings` screen; other cards are configuration placeholders |

*(Included explicitly for transparent client communication and scoping.)*

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.14.0`) — Web, Android, Windows
- **State Management:** `flutter_riverpod` `^3.5.0`
- **Routing:** `go_router` `^18.1.5`
- **Networking:** `dio` `^5.11.1` (with web and mobile/desktop adapters)
- **Utilities & UI:** `file_picker`, `intl`, `google_fonts`, `shared_preferences`, `material_ui`

---

## Local Setup (Developer Quick Start)

1. Install packages:
   ```powershell
   flutter pub get
   ```
2. Set the backend API URL in `.env.local`:
   - `API_URL=http://localhost:8000/api`
3. Run the app on your target platform:
   ```powershell
   # Web (Chrome)
   flutter run -d chrome

   # Windows Desktop
   flutter run -d windows

   # Android (emulator or device)
   flutter run
   ```
4. Build for web production:
   ```powershell
   flutter build web
   ```

> **Note:** Make sure `django-backend` is running on port `8000` for login and live data during local development.
