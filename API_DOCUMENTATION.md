# Hospital Appointment Management System - API Documentation

## 🎯 Overview

A comprehensive Ruby on Rails 8 API-only backend for managing hospital appointments with role-based access control, conflict detection, and real-time reporting.

**API Base URL:** `http://localhost:3000/api/v1`

**Test Status:** ✅ **178 passing RSpec tests** (60 model + 118 request specs)

---

## 🔐 Authentication

All API endpoints (except auth endpoints) require JWT authentication.

### Include in Request Headers:

```
Authorization: Bearer <your_jwt_token>
```

---

## 📋 API Endpoints

### 1. Authentication (`/api/v1/auth`)

#### Register

- **POST** `/api/v1/auth/register`
- **Description:** Register a new user (patient, doctor, or admin)
- **Body:**

```json
{
  "user": {
    "full_name": "John Doe",
    "email": "john@example.com",
    "password": "SecurePass123!",
    "password_confirmation": "SecurePass123!",
    "role": "PATIENT"
  },
  "patient": {
    "phone": "555-0123",
    "date_of_birth": "1990-05-15"
  }
}
```

- **Response:** `201 Created`

```json
{
  "data": {
    "token": "eyJhbGciOiJIUzI1NiJ9...",
    "user": {
      "id": "uuid",
      "full_name": "John Doe",
      "email": "john@example.com",
      "role": "PATIENT"
    }
  }
}
```

#### Login

- **POST** `/api/v1/auth/login`
- **Body:**

```json
{
  "email": "john@example.com",
  "password": "SecurePass123!"
}
```

- **Response:** `200 OK`

```json
{
  "data": {
    "token": "eyJhbGciOiJIUzI1NiJ9...",
    "user": { ... }
  }
}
```

#### Logout

- **POST** `/api/v1/auth/logout`
- **Headers:** `Authorization: Bearer <token>`
- **Response:** `200 OK`

---

### 2. Specialties (`/api/v1/specialties`)

#### List All Specialties

- **GET** `/api/v1/specialties`
- **Auth:** Required
- **Response:** `200 OK`

```json
{
  "data": [
    {
      "id": "uuid",
      "name": "Cardiology",
      "description": "Heart and cardiovascular care",
      "created_at": "2025-11-22T10:00:00.000Z",
      "updated_at": "2025-11-22T10:00:00.000Z"
    }
  ]
}
```

#### Get Specialty

- **GET** `/api/v1/specialties/:id`
- **Auth:** Required
- **Response:** `200 OK`

#### Create Specialty (Admin Only)

- **POST** `/api/v1/specialties`
- **Auth:** Required (Admin)
- **Body:**

```json
{
  "specialty": {
    "name": "Neurology",
    "description": "Nervous system treatment"
  }
}
```

- **Response:** `201 Created`

#### Update Specialty (Admin Only)

- **PATCH** `/api/v1/specialties/:id`
- **Auth:** Required (Admin)
- **Response:** `200 OK`

#### Delete Specialty (Admin Only)

- **DELETE** `/api/v1/specialties/:id`
- **Auth:** Required (Admin)
- **Response:** `200 OK`

---

### 3. Doctors (`/api/v1/doctors`)

#### List Doctors

- **GET** `/api/v1/doctors`
- **Query Params:** `specialty_id` (optional)
- **Auth:** Required
- **Example:** `GET /api/v1/doctors?specialty_id=<uuid>`
- **Response:** `200 OK`

```json
{
  "data": [
    {
      "id": "uuid",
      "room_number": "101",
      "user": {
        "id": "uuid",
        "full_name": "Dr. Sarah Johnson",
        "email": "dr.johnson@hospital.com"
      },
      "specialty": {
        "id": "uuid",
        "name": "Cardiology"
      }
    }
  ]
}
```

#### Get Doctor

- **GET** `/api/v1/doctors/:id`
- **Auth:** Required
- **Response:** `200 OK`

#### Get Available Doctors

- **GET** `/api/v1/doctors/available`
- **Query Params:**
  - `specialty_id` (optional)
  - `date` (optional, format: YYYY-MM-DD)
- **Auth:** Required
- **Response:** `200 OK`

#### Create Doctor (Admin Only)

- **POST** `/api/v1/doctors`
- **Auth:** Required (Admin)
- **Body:**

```json
{
  "user": {
    "full_name": "Dr. John Smith",
    "email": "dr.smith@hospital.com",
    "password": "Doctor123!",
    "password_confirmation": "Doctor123!"
  },
  "doctor": {
    "specialty_id": "uuid",
    "room_number": "205"
  }
}
```

- **Response:** `201 Created`

#### Update Doctor (Admin Only)

- **PATCH** `/api/v1/doctors/:id`
- **Auth:** Required (Admin)
- **Response:** `200 OK`

---

### 4. Appointments (`/api/v1/appointments`)

#### List Appointments (Role-Based Filtering)

- **GET** `/api/v1/appointments`
- **Query Params:**
  - `status` (optional): `PENDING`, `CONFIRMED`, `CANCELLED`
  - `date` (optional): `YYYY-MM-DD`
- **Auth:** Required
- **Behavior:**
  - **Patients:** See only their own appointments
  - **Doctors:** See only their assigned appointments
  - **Admins:** See all appointments
- **Response:** `200 OK`

```json
{
  "data": [
    {
      "id": "uuid",
      "scheduled_at": "2025-11-23T10:00:00.000Z",
      "status": "PENDING",
      "notes": "Annual checkup",
      "patient": {
        "id": "uuid",
        "user": { ... },
        "phone": "555-0123",
        "date_of_birth": "1990-05-15"
      },
      "doctor": {
        "id": "uuid",
        "user": { ... },
        "specialty": { ... },
        "room_number": "101"
      }
    }
  ]
}
```

#### Get Appointment

- **GET** `/api/v1/appointments/:id`
- **Auth:** Required (owner, assigned doctor, or admin)
- **Response:** `200 OK` or `403 Forbidden`

#### Create Appointment

- **POST** `/api/v1/appointments`
- **Auth:** Required (Patient or Admin)
- **Patients:** Auto-assigned to their patient profile
- **Admins:** Can specify `patient_id`
- **Body (Patient):**

```json
{
  "appointment": {
    "doctor_id": "uuid",
    "scheduled_at": "2025-11-25T10:00:00Z",
    "notes": "Regular checkup"
  }
}
```

- **Body (Admin):**

```json
{
  "appointment": {
    "patient_id": "uuid",
    "doctor_id": "uuid",
    "scheduled_at": "2025-11-25T10:00:00Z",
    "notes": "Regular checkup"
  }
}
```

- **Response:** `201 Created`
- **Validations:**
  - Scheduled time must be in the future
  - No conflicting appointments (30-minute window)
- **Errors:** `422 Unprocessable Entity`

```json
{
  "errors": ["Scheduled at doctor has a conflicting appointment at this time"]
}
```

#### Update Appointment (Role-Based Field Restrictions)

- **PATCH** `/api/v1/appointments/:id`
- **Auth:** Required
- **Allowed Fields by Role:**
  - **Patients:** `notes`, `status` (can cancel, cannot confirm)
  - **Doctors:** `status`, `notes` (can confirm/cancel, cannot change patient/doctor/time)
  - **Admins:** All fields
- **Body:**

```json
{
  "appointment": {
    "status": "CONFIRMED",
    "notes": "Updated notes"
  }
}
```

- **Response:** `200 OK`

#### Delete Appointment

- **DELETE** `/api/v1/appointments/:id`
- **Auth:** Required (Patient owner or Admin)
- **Note:** Doctors cannot delete appointments (they can only cancel via update)
- **Response:** `200 OK` or `403 Forbidden`

---

### 5. Reports (`/api/v1/reports`)

#### Daily Summary (Admin Only)

- **GET** `/api/v1/reports/daily_summary`
- **Query Params:** `date` (optional, defaults to today, format: YYYY-MM-DD)
- **Auth:** Required (Admin only)
- **Example:** `GET /api/v1/reports/daily_summary?date=2025-11-23`
- **Response:** `200 OK`

```json
{
  "data": {
    "date": "2025-11-23",
    "total_appointments": 10,
    "confirmed_count": 5,
    "pending_count": 3,
    "cancelled_count": 2,
    "by_specialty": [
      {
        "specialty_id": "uuid",
        "specialty_name": "Cardiology",
        "total": 4,
        "confirmed": 2,
        "pending": 1,
        "cancelled": 1
      }
    ],
    "by_doctor": [
      {
        "doctor_id": "uuid",
        "doctor_name": "Dr. Sarah Johnson",
        "specialty_name": "Cardiology",
        "total": 2,
        "confirmed": 1,
        "pending": 1,
        "cancelled": 0
      }
    ]
  }
}
```

---

## 🔒 Authorization Rules

### Specialties

- **View:** Any authenticated user
- **Create/Update/Delete:** Admin only

### Doctors

- **View:** Any authenticated user
- **Create/Update:** Admin only
- **Delete:** Not implemented (soft delete recommended)

### Appointments

- **View:** Owner, assigned doctor, or admin
- **Create:** Patient (own) or admin (any patient)
- **Update:** Owner, assigned doctor, or admin (with field restrictions)
- **Delete:** Patient (own) or admin only

### Reports

- **All:** Admin only

---

## 📊 Status Codes

- `200 OK` - Success
- `201 Created` - Resource created
- `400 Bad Request` - Invalid request format
- `401 Unauthorized` - Missing or invalid token
- `403 Forbidden` - Insufficient permissions
- `404 Not Found` - Resource not found
- `422 Unprocessable Entity` - Validation errors

---

## 🧪 Test Credentials

### Admin

- **Email:** `admin@hospital.com`
- **Password:** `Admin123!`

### Doctor

- **Email:** `dr.johnson@hospital.com`
- **Password:** `Doctor123!`

### Patient

- **Email:** `patient1@example.com`
- **Password:** `Patient123!`

---

## 🚀 Getting Started

1. **Setup Database:**

   ```bash
   rails db:create db:migrate db:seed
   ```

2. **Start Server:**

   ```bash
   rails server
   ```

3. **Run Tests:**

   ```bash
   bundle exec rspec
   # 178 examples, 0 failures
   ```

4. **Test with curl:**

   ```bash
   # Login
   curl -X POST http://localhost:3000/api/v1/auth/login \
     -H "Content-Type: application/json" \
     -d '{"email":"patient1@example.com","password":"Patient123!"}'

   # Get appointments (use token from login)
   curl http://localhost:3000/api/v1/appointments \
     -H "Authorization: Bearer <your_token>"
   ```

---

## 🏗️ Architecture Highlights

- **Rails 7.2.3** API-only mode
- **PostgreSQL** with UUID primary keys
- **JWT Authentication** (24-hour expiration)
- **Pundit Authorization** (role-based access control)
- **RSpec + FactoryBot** (comprehensive test coverage)
- **Conflict Detection** (30-minute appointment window)
- **CORS** configured for frontend (localhost:5173)

---

## 📝 Business Logic

### Appointment Conflict Detection

- Prevents double-booking doctors
- Checks 30-minute window before/after scheduled time
- Only applies to CONFIRMED appointments
- Works on both create and update operations

### Role-Based Access Control

- **PATIENT:** Book own appointments, view own records, cancel own appointments
- **DOCTOR:** View assigned appointments, confirm/cancel appointments (cannot reschedule)
- **ADMIN:** Full system access, manage all resources, view reports

### Appointment Status Workflow

```
PENDING → CONFIRMED → CANCELLED
   ↓         ↓
CANCELLED  CANCELLED
```

---

## 🔗 Frontend Integration

**Frontend URL:** `http://localhost:5173` (configured in CORS)

### Token Storage

Store JWT token in localStorage or sessionStorage:

```javascript
localStorage.setItem("authToken", token);
const token = localStorage.getItem("authToken");
```

### API Calls Example (JavaScript/React)

```javascript
const API_BASE = "http://localhost:3000/api/v1";

// Login
const login = async (email, password) => {
  const response = await fetch(`${API_BASE}/auth/login`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email, password }),
  });
  const data = await response.json();
  localStorage.setItem("authToken", data.data.token);
  return data;
};

// Get Appointments
const getAppointments = async () => {
  const token = localStorage.getItem("authToken");
  const response = await fetch(`${API_BASE}/appointments`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  return await response.json();
};
```

---

## 📦 Seed Data Summary

- **1** Admin user
- **5** Medical specialties
- **10** Doctors (2 per specialty)
- **20** Patients
- **30** Appointments (spanning next 7 days, mix of statuses)

---

**Built with ❤️ using Rails 8, TDD, and best practices**
