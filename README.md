# 🏥 Hospital Appointment Management System - Backend

A comprehensive Ruby on Rails 8 API-only backend for managing hospital appointments with JWT authentication, role-based authorization, conflict detection, and real-time reporting.

## ✨ Features

- **JWT Authentication** - Secure token-based authentication with 24-hour expiration
- **Role-Based Access Control** - Three user roles: PATIENT, DOCTOR, ADMIN
- **Appointment Management** - Complete CRUD with conflict detection
- **Conflict Detection** - Prevents double-booking doctors (30-minute window)
- **Real-Time Reports** - Daily summaries with specialty/doctor breakdowns
- **Comprehensive Testing** - **178 passing RSpec tests** (TDD approach)
- **UUID Primary Keys** - Enhanced security and scalability
- **CORS Configured** - Ready for frontend integration

## 🛠️ Tech Stack

- **Ruby** 3.3.5
- **Rails** 7.2.3 (API-only)
- **PostgreSQL** with UUID support
- **JWT** for authentication
- **Pundit** for authorization
- **RSpec** + FactoryBot for testing
- **Faker** for seed data generation

## 📋 Prerequisites

- Ruby 3.3.5
- PostgreSQL 14+
- Bundler 2+

## 🚀 Getting Started

### 1. Clone the Repository

```bash
git clone <repository-url>
cd backend
```

### 2. Install Dependencies

```bash
bundle install
```

### 3. Setup Database

```bash
# Create and migrate database
rails db:create
rails db:migrate

# Seed with sample data (optional but recommended)
rails db:seed
```

### 4. Start the Server

```bash
rails server
# Server runs on http://localhost:3000
```

### 5. Verify Installation

```bash
# Run the test suite
bundle exec rspec

# Expected output: 178 examples, 0 failures
```

## 🧪 Running Tests

```bash
# Run all tests
bundle exec rspec

# Run specific test file
bundle exec rspec spec/models/user_spec.rb

# Run with documentation format
bundle exec rspec --format documentation

# Run Cucumber features
bundle exec cucumber
```

## 📊 Test Coverage

- **60** Model tests (validations, associations, business logic)
- **23** Auth API tests (register, login, logout)
- **17** Specialties API tests (full CRUD)
- **27** Doctors API tests (CRUD + available endpoint)
- **42** Appointments API tests (role-based filtering, conflict detection)
- **9** Reports API tests (daily summaries, admin-only)

**Total: 178 passing tests** ✅

## 🗂️ Project Structure

```
backend/
├── app/
│   ├── controllers/
│   │   └── api/v1/          # API endpoints (Auth, Specialties, Doctors, Appointments, Reports)
│   ├── models/              # Domain models (User, Patient, Doctor, Specialty, Appointment)
│   ├── policies/            # Pundit authorization policies
│   └── lib/
│       └── jwt_config.rb    # JWT encoding/decoding logic
├── config/
│   ├── routes.rb            # API routes
│   ├── database.yml         # Database configuration
│   └── initializers/        # CORS, Pundit setup
├── db/
│   ├── migrate/             # Database migrations
│   └── seeds.rb             # Sample data generator
├── spec/
│   ├── models/              # Model tests
│   ├── requests/            # Request (integration) tests
│   ├── factories/           # FactoryBot test data factories
│   └── support/             # Test helpers and configuration
├── features/                # Cucumber BDD features
└── API_DOCUMENTATION.md     # Comprehensive API docs
```

## 🔑 Seed Data Credentials

After running `rails db:seed`, you can use these credentials:

### Admin

- **Email:** admin@hospital.com
- **Password:** Admin123!

### Doctor

- **Email:** dr.johnson@hospital.com
- **Password:** Doctor123!

### Patient

- **Email:** patient1@example.com (through patient20@example.com)
- **Password:** Patient123!

## 📡 API Endpoints

### Base URL

```
http://localhost:3000/api/v1
```

### Authentication

- `POST /auth/register` - Register new user
- `POST /auth/login` - Login and get JWT token
- `POST /auth/logout` - Logout (requires auth)

### Specialties

- `GET /specialties` - List all specialties
- `GET /specialties/:id` - Get specialty details
- `POST /specialties` - Create specialty (admin only)
- `PATCH /specialties/:id` - Update specialty (admin only)
- `DELETE /specialties/:id` - Delete specialty (admin only)

### Doctors

- `GET /doctors` - List doctors (optional: `?specialty_id=<uuid>`)
- `GET /doctors/:id` - Get doctor details
- `GET /doctors/available` - Get available doctors
- `POST /doctors` - Create doctor (admin only)
- `PATCH /doctors/:id` - Update doctor (admin only)

### Appointments

- `GET /appointments` - List appointments (role-based filtering)
- `GET /appointments/:id` - Get appointment details
- `POST /appointments` - Create appointment (patient/admin)
- `PATCH /appointments/:id` - Update appointment (role-based)
- `DELETE /appointments/:id` - Delete appointment (patient/admin)

### Reports

- `GET /reports/daily_summary?date=YYYY-MM-DD` - Daily summary (admin only)

**📖 Full API documentation:** See [API_DOCUMENTATION.md](./API_DOCUMENTATION.md)

## 🔐 Authentication

All endpoints (except auth endpoints) require a JWT token in the header:

```bash
Authorization: Bearer <your_jwt_token>
```

### Example: Login and Make Request

```bash
# 1. Login
TOKEN=$(curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"patient1@example.com","password":"Patient123!"}' \
  | jq -r '.data.token')

# 2. Get appointments
curl http://localhost:3000/api/v1/appointments \
  -H "Authorization: Bearer $TOKEN"
```

## 🎭 Role-Based Access Control

### Patient

- View their own appointments
- Book new appointments
- Cancel their own appointments
- View doctors and specialties

### Doctor

- View their assigned appointments
- Confirm/cancel appointments
- Cannot reschedule or delete appointments

### Admin

- Full system access
- Manage all resources (users, doctors, specialties, appointments)
- Access reports and analytics
- Create appointments for any patient

## 🛡️ Business Rules

### Appointment Conflict Detection

- Prevents double-booking of doctors
- Checks ±30 minutes from scheduled time
- Only applies to CONFIRMED appointments
- Validates on both create and update operations

### Appointment Status Workflow

```
PENDING → CONFIRMED
   ↓         ↓
CANCELLED  CANCELLED
```

## 🌐 CORS Configuration

The API is configured to accept requests from:

- `http://localhost:5173` (Vite default)
- `http://localhost:3001`
- `http://127.0.0.1:5173`

To modify CORS settings, edit `config/initializers/cors.rb`

## 🔧 Environment Variables

Create a `.env` file in the root directory:

```env
DATABASE_URL=postgresql://localhost/hospital_appointments_development
JWT_SECRET_KEY=your_secret_key_here
RAILS_ENV=development
```

## 📦 Database Schema

### Core Models

- **User** - Authentication and role management
- **Patient** - Patient-specific information (phone, DOB)
- **Doctor** - Doctor-specific information (specialty, room number)
- **Specialty** - Medical specialties
- **Appointment** - Appointment scheduling with conflict detection

### Relationships

```
User (1) ──→ (0..1) Patient
User (1) ──→ (0..1) Doctor
Doctor (N) ──→ (1) Specialty
Appointment (N) ──→ (1) Patient
Appointment (N) ──→ (1) Doctor
```

## 🐛 Troubleshooting

### Database Connection Issues

```bash
# Check PostgreSQL is running
pg_isready

# Reset database
rails db:drop db:create db:migrate db:seed
```

### Test Failures

```bash
# Clean test database
RAILS_ENV=test rails db:reset

# Run tests with verbose output
bundle exec rspec --format documentation
```

### JWT Token Issues

- Ensure `JWT_SECRET_KEY` is set in environment
- Tokens expire after 24 hours
- Check Authorization header format: `Bearer <token>`

## 📈 Performance Considerations

- Uses eager loading (`.includes`) to prevent N+1 queries
- UUID primary keys for better scalability
- Database indexes on frequently queried columns
- Transaction-based test strategy for speed

## 🚢 Deployment

### Heroku

```bash
# Create app
heroku create your-app-name

# Add PostgreSQL
heroku addons:create heroku-postgresql:mini

# Set environment variables
heroku config:set JWT_SECRET_KEY=your_production_secret

# Deploy
git push heroku main

# Migrate database
heroku run rails db:migrate db:seed
```

### Docker (Optional)

```bash
# Build image
docker build -t hospital-api .

# Run container
docker run -p 3000:3000 hospital-api
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for your changes
4. Ensure all tests pass (`bundle exec rspec`)
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## 📄 License

This project is licensed under the MIT License.

## 👥 Authors

Built with ❤️ following TDD/BDD best practices

## 📞 Support

For issues, questions, or contributions, please open an issue on GitHub.

---

**Happy Coding! 🚀**
