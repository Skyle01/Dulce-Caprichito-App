# Dulce Caprichito - Bakery Management System

An integrated system for inventory management and real-time sales tracking, designed to optimize the operations of bakeries and pastry shops. This full-stack application streamlines order management, ingredient inventory control, recipe tracking, and financial analytics in a single platform.

---

## Technology Stack

The project is built with modern technologies designed for scalability and real-time performance:

- **Backend**: Node.js with Express.js REST API
- **Database**: MySQL with Third Normal Form (3NF) architecture
- **Frontend**: Flutter with Material Design 3
- **Authentication**: JWT (JSON Web Tokens) with secure token-based verification
- **Development Tools**: Nodemon, npm, Dart SDK

---

## Key Features

- **Secure Authentication**: JWT-based login system with 7-day token expiration
- **Advanced Inventory Management**: Real-time ingredient tracking with expiration dates and automatic quantity deduction based on recipes
- **Recipe-Based Cost Calculation**: Automatic cost computation from ingredient consumption per product
- **Complete Order Management**: Create, update, and track orders from creation to delivery with status management
- **Financial Analytics**: Monthly profit/loss reports, revenue tracking, and inventory valuation in real-time
- **Product Management**: Full CRUD operations for bakery products with detailed pricing and cost analysis
- **Purchase Order Tracking**: Monitor ingredient purchases and supplier management
- **Responsive Design**: Mobile-first Flutter application compatible with Android, iOS, and web platforms

---

## Project Architecture

### Database Design (Third Normal Form)

The system uses a normalized relational database with the following core entities:

- **users**: Authentication and admin management
- **products**: Bakery items catalog with pricing
- **ingredients**: Inventory items with quantity tracking
- **recipes**: Product formulations linking products to ingredients
- **orders**: Customer orders with fulfillment tracking
- **purchases**: Ingredient acquisition records
- **finances**: Aggregated metrics for reporting

#### Entity-Relationship Diagram
![Dulce Caprichito Database Schema](screenshots/ER.png)
This diagram illustrates the normalized database structure with proper relationships, ensuring data integrity and efficient queries across all modules.

### MVC Structure

**Backend** (`/backend`):
```
src/
├── server.js           # Express app configuration
├── db.js               # MySQL connection pool
├── controllers/        # Business logic for each resource
│   ├── authController.js
│   ├── productController.js
│   ├── ingredientController.js
│   ├── orderController.js
│   ├── financeController.js
│   └── purchaseController.js
└── routes/            # API endpoint definitions
    ├── authRoutes.js
    ├── productRoutes.js
    ├── ingredientRoutes.js
    ├── orderRoutes.js
    ├── financeRoutes.js
    └── purchaseRoutes.js
```

**Frontend** (`/frontend`):
```
lib/
├── main.dart              # App entry point and theming
├── screens/               # UI pages (login, home, inventory, etc.)
├── widgets/               # Reusable Flutter components
├── services/              # API communication and authentication
├── models/                # Data models
└── database/              # Local data persistence
```

---

## User Interface Gallery

### Login & Authentication
![Dulce Caprichito Login Screen](screenshots/Login.png)
Secure JWT-based authentication ensuring only authorized admin access to the system.

### Dashboard Overview
![Dulce Caprichito Home Screen](screenshots/homescreen.png)
Central dashboard displaying key metrics including revenue, pending orders, profit margins, and inventory value at a glance.

### Inventory Management
![Dulce Caprichito Inventory](screenshots/Inventory.png)
Complete ingredient tracking with real-time quantities, expiration dates, cost analysis, and automatic deduction based on orders.

### Financial Analytics
![Dulce Caprichito Finances](screenshots/Finances.png)
Comprehensive financial reports showing monthly revenue, costs, profit margins, and trend analysis for business decision-making.

### Product Catalog
![Dulce Caprichito Products](screenshots/products.png)
Management interface for bakery products with recipe configuration and pricing optimization.

### Order Management
![Dulce Caprichito Orders](screenshots/orders.png)
Order tracking system with customer details, delivery scheduling, status updates, and profitability analysis per order.

---

## Getting Started

### Prerequisites

- Node.js (v14+) and npm
- Flutter SDK (v3.8+)
- MySQL Server (v8.0+)
- Git

### Backend Setup

1. Navigate to the backend directory:
```bash
cd backend
```

2. Install dependencies:
```bash
npm install
```

3. Configure environment variables (create `.env` file):
```
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=dulce_caprichito
JWT_SECRET=dulce_caprichito_secret_key_2024
PORT=3001
```

4. Set up MySQL database:
```sql
CREATE DATABASE dulce_caprichito;
-- Import the database schema
SOURCE schema.sql;
```

5. Start the development server:
```bash
npm run dev
```

The API will be available at `http://localhost:3001`

### Frontend Setup

1. Navigate to the frontend directory:
```bash
cd frontend
```

2. Install Flutter dependencies:
```bash
flutter pub get
```

3. Configure API endpoint (in `lib/services/http_helper.dart`):

For **local development** on the emulator:
```dart
const String BASE_URL = 'http://localhost:3001/api';
```

For **physical device or network testing**, replace `localhost` with your machine's local IP address:
```dart
const String BASE_URL = 'http://192.168.x.x:3001/api';
```
Find your local IP by running `ipconfig` (Windows) or `ifconfig` (Mac/Linux) and use the IPv4 address from your active network adapter.

4. Run the application:
```bash
flutter run
```

### Database Schema

The project uses MySQL with normalized structure. Key tables include:

- `products` - Bakery items catalog
- `ingredients` - Inventory tracking
- `recipes` - Product formulations
- `orders` - Customer orders
- `purchases` - Supplier purchases
- `users` - Authentication

---

## API Endpoints

### Authentication
- `POST /api/auth/login` - User authentication
- `POST /api/auth/logout` - Session termination

### Products
- `GET /api/products` - Retrieve all products
- `POST /api/products` - Create new product
- `PUT /api/products/:id` - Update product
- `DELETE /api/products/:id` - Delete product

### Inventory
- `GET /api/ingredients` - List all ingredients
- `POST /api/ingredients` - Add ingredient
- `PUT /api/ingredients/:id` - Update ingredient quantity
- `DELETE /api/ingredients/:id` - Remove ingredient

### Orders
- `GET /api/orders` - Get active orders
- `POST /api/orders` - Create order
- `PUT /api/orders/:id` - Update order status
- `DELETE /api/orders/:id` - Archive order

### Financial Reports
- `GET /api/finances/summary` - Overall metrics
- `GET /api/finances/monthly` - Monthly statistics by year

### Purchases
- `GET /api/purchases` - View purchase history
- `POST /api/purchases` - Record new purchase
- `PUT /api/purchases/:id` - Update purchase details

---

## Performance & Security

- **Token Authentication**: JWT tokens with 7-day expiration for session management
- **Secure Token Verification**: Middleware-based token validation on protected routes
- **Request Validation**: Input sanitization on all API endpoints
- **Database Normalization**: Third Normal Form (3NF) reduces redundancy and improves query efficiency
- **CORS Protection**: Controlled cross-origin requests to prevent unauthorized access
- **Real-time Updates**: Live inventory synchronization across users
- **Password Security**: Credentials stored with industry-standard practices (implement bcrypt in production)
- **Error Handling**: Graceful error responses without exposing sensitive information

### Production Security Recommendations

For production deployment, implement the following security enhancements:

1. **Password Hashing**: Replace plain text credentials with bcrypt-hashed passwords stored in the database
2. **Environment Variables**: Store JWT_SECRET, DB credentials, and API keys in secure environment variables (never hardcode)
3. **HTTPS/TLS**: Enforce encrypted communication between frontend and backend
4. **Token Refresh**: Implement refresh token mechanism for improved security
5. **Rate Limiting**: Add request throttling to prevent brute force attacks
6. **Input Validation**: Strengthen validation rules and implement parameterized queries
7. **Audit Logging**: Log authentication attempts and sensitive operations for compliance

---

## Future Enhancements

- Multi-user support with role-based access control
- Cloud database integration for remote access
- Automated email notifications for expiring ingredients
- Advanced reporting with export to PDF/Excel
- Integration with payment gateways
- Mobile app distribution (Google Play, App Store)

---

## Project Statistics

- **Backend Files**: 12 (controllers, routes, configuration)
- **Frontend Screens**: 10 (login, home, inventory, orders, finances, products, and more)
- **API Endpoints**: 25+
- **Database Tables**: 7 (normalized schema)
- **Development Time**: Full-stack implementation with complete CRUD operations

---

## Contributing

This is a portfolio project. For suggestions or improvements, please feel free to fork and submit pull requests.

---

## License

This project is provided as-is for portfolio purposes. All rights reserved.

---

## Contact & Portfolio

For more information about this project and other work:

- **GitHub**: https://github.com/Skyle01
- **Email**: richardcalderon350@yahoo.com

---

**Project Name**: Dulce Caprichito  
**Version**: 1.0.0  
**Last Updated**: January 2026
