# Postman API Collection

This folder contains the Postman collection and environments for testing the MedConnect Hospital API.

## 📁 Files

- **MedConnect-API.postman_collection.json** - Complete API collection with all endpoints
- **MedConnect-Development.postman_environment.json** - Development environment (localhost:3000)
- **MedConnect-Production.postman_environment.json** - Production environment template

## 🚀 Quick Start

### 1. Import into Postman

**Option A: Postman Desktop App**

1. Open Postman
2. Click "Import" button (top left)
3. Select both files:
   - `MedConnect-API.postman_collection.json`
   - `MedConnect-Development.postman_environment.json`
4. Click "Import"

**Option B: Using Newman (CLI)**

```bash
# Install Newman globally
npm install -g newman

# Run collection with development environment
newman run postman/MedConnect-API.postman_collection.json \
  --environment postman/MedConnect-Development.postman_environment.json
```

### 2. Select Environment

1. In Postman, click the environment dropdown (top right)
2. Select "MedConnect Development"

### 3. Start Testing

1. Make sure your Rails backend is running:

   ```bash
   cd backend
   bundle exec rails s
   ```

2. Start with Authentication:

   - Go to **Authentication → Login Patient**
   - Click "Send"
   - The `auth_token` will be automatically saved to environment variables

3. Test other endpoints (they will use the saved token automatically)

## 📚 Collection Structure

### 🔐 Authentication (5 requests)

- **Register Patient** - Create new patient account
- **Login Patient** - Login as patient (patient1@example.com / Patient123!)
- **Login Doctor** - Login as doctor (dr.yilmaz@hospital.com / Doctor123!)
- **Login Admin** - Login as admin (admin@hospital.com / Admin123!)
- **Logout** - Logout current user

### 🏥 Specialties (5 requests)

- **Get All Specialties** - List all medical specialties
- **Get Specialty by ID** - Get single specialty details
- **Create Specialty** (Admin) - Add new specialty
- **Update Specialty** (Admin) - Update specialty details
- **Delete Specialty** (Admin) - Remove specialty

### 👨‍⚕️ Doctors (6 requests)

- **Get All Doctors** - List all doctors
- **Get Doctors by Specialty** - Filter doctors by specialty
- **Get Doctor by ID** - Get single doctor details
- **Get Available Doctors** - Check doctor availability
- **Create Doctor** (Admin) - Add new doctor
- **Update Doctor** (Admin) - Update doctor details

### 📅 Appointments (8 requests)

- **Get My Appointments** - List user's appointments
- **Get Appointments by Status** - Filter by PENDING/CONFIRMED/CANCELLED
- **Get Appointments by Date** - Filter by specific date
- **Get Appointment by ID** - Get single appointment details
- **Create Appointment** (Patient) - Book new appointment
- **Update Appointment Status** (Doctor) - Confirm/update appointment
- **Cancel Appointment** - Cancel appointment
- **Delete Appointment** - Remove appointment

### 📊 Reports (2 requests)

- **Get Daily Summary** (Admin) - Today's statistics
- **Get Daily Summary by Date** (Admin) - Specific date statistics

## 🔑 Environment Variables

The collection uses these environment variables (auto-populated after login):

| Variable         | Description                      | Example                        |
| ---------------- | -------------------------------- | ------------------------------ |
| `base_url`       | API base URL                     | `http://localhost:3000/api/v1` |
| `auth_token`     | JWT authentication token         | Auto-set after login           |
| `user_id`        | Current user ID                  | Auto-set after login           |
| `user_role`      | User role (PATIENT/DOCTOR/ADMIN) | Auto-set after login           |
| `specialty_id`   | Selected specialty ID            | Set manually or from response  |
| `doctor_id`      | Selected doctor ID               | Set manually or from response  |
| `appointment_id` | Selected appointment ID          | Auto-set after creation        |

## 🎯 Common Test Flows

### Flow 1: Patient Books Appointment

1. **Login as Patient**

   ```
   Authentication → Login Patient
   ```

2. **Get Specialties**

   ```
   Specialties → Get All Specialties
   Copy a specialty_id from response
   ```

3. **Get Doctors for Specialty**

   ```
   Doctors → Get Doctors by Specialty
   Paste specialty_id in query parameter
   Copy a doctor_id from response
   ```

4. **Create Appointment**

   ```
   Appointments → Create Appointment
   Paste doctor_id in request body
   Update scheduled_at to future date/time
   ```

5. **View Appointments**
   ```
   Appointments → Get My Appointments
   ```

### Flow 2: Doctor Manages Appointments

1. **Login as Doctor**

   ```
   Authentication → Login Doctor
   ```

2. **View My Appointments**

   ```
   Appointments → Get My Appointments
   ```

3. **Confirm Appointment**
   ```
   Appointments → Update Appointment Status
   Change status to "CONFIRMED"
   ```

### Flow 3: Admin Creates Doctor

1. **Login as Admin**

   ```
   Authentication → Login Admin
   ```

2. **Get Specialties**

   ```
   Specialties → Get All Specialties
   Copy a specialty_id
   ```

3. **Create Doctor**
   ```
   Doctors → Create Doctor
   Update user details and specialty_id
   ```

## 🧪 Testing with Newman (CLI)

### Run Entire Collection

```bash
newman run postman/MedConnect-API.postman_collection.json \
  --environment postman/MedConnect-Development.postman_environment.json
```

### Run Specific Folder

```bash
# Test only Authentication endpoints
newman run postman/MedConnect-API.postman_collection.json \
  --environment postman/MedConnect-Development.postman_environment.json \
  --folder "Authentication"
```

### Generate HTML Report

```bash
# Install reporter
npm install -g newman-reporter-html

# Run with HTML report
newman run postman/MedConnect-API.postman_collection.json \
  --environment postman/MedConnect-Development.postman_environment.json \
  --reporters cli,html \
  --reporter-html-export newman-report.html
```

### Run with Iteration Data

```bash
newman run postman/MedConnect-API.postman_collection.json \
  --environment postman/MedConnect-Development.postman_environment.json \
  --iteration-data test-data.json
```

## 🔧 Troubleshooting

### Issue: "Unauthorized" errors

**Solution:**

1. Run a login request first (Patient/Doctor/Admin)
2. Check that `auth_token` is saved in environment
3. Verify Authorization header is set to `Bearer {{auth_token}}`

### Issue: "Not Found" errors

**Solution:**

1. Check that IDs in request are valid
2. Run "Get All" request first to get valid IDs
3. Copy ID from response and paste into request

### Issue: "Validation failed" errors

**Solution:**

1. Check request body format matches examples
2. Ensure required fields are present
3. Check data types (strings, dates, etc.)

### Issue: Connection refused

**Solution:**

1. Start Rails backend: `cd backend && bundle exec rails s`
2. Verify server is running on port 3000
3. Check `base_url` in environment matches server URL

## 📝 Test Credentials

### Patient Account

- **Email:** patient1@example.com
- **Password:** Patient123!

### Doctor Account

- **Email:** dr.yilmaz@hospital.com
- **Password:** Doctor123!

### Admin Account

- **Email:** admin@hospital.com
- **Password:** Admin123!

## 🔄 CI/CD Integration

### GitHub Actions Example

```yaml
- name: Run API Tests
  run: |
    npm install -g newman
    newman run postman/MedConnect-API.postman_collection.json \
      --environment postman/MedConnect-Production.postman_environment.json \
      --reporters cli,json \
      --reporter-json-export test-results.json
```

### GitLab CI Example

```yaml
api_tests:
  script:
    - npm install -g newman
    - newman run postman/MedConnect-API.postman_collection.json
      --environment postman/MedConnect-Production.postman_environment.json
```

## 📚 Additional Resources

- [Postman Documentation](https://learning.postman.com/)
- [Newman Documentation](https://github.com/postmanlabs/newman)
- [API Documentation](../backend/API_DOCUMENTATION.md)

## 🤝 Contributing

When adding new endpoints:

1. Add request to appropriate folder in collection
2. Include test scripts to save response data
3. Add example in this README
4. Test with Newman before committing
