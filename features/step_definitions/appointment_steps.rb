# frozen_string_literal: true

# Background steps
Given('the following specialties exist:') do |table|
  table.hashes.each do |row|
    Specialty.create!(
      name: row['name'],
      description: row['description']
    )
  end
end

Given('the following doctors exist:') do |table|
  table.hashes.each do |row|
    specialty = Specialty.find_by(name: row['specialty'])
    user = User.create!(
      full_name: row['full_name'],
      email: row['email'],
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'DOCTOR'
    )
    Doctor.create!(
      user: user,
      specialty: specialty,
      room_number: row['room_number']
    )
  end
end

# Registration and Authentication steps
When('I register as a new patient with:') do |table|
  data = table.rows_hash
  @registration_data = {
    user: {
      full_name: data['full_name'],
      email: data['email'],
      password: data['password'],
      password_confirmation: data['password'],
      role: 'PATIENT'
    },
    patient: {
      phone: data['phone'],
      date_of_birth: data['date_of_birth']
    }
  }
  
  post '/api/v1/auth/register', 
       params: @registration_data.to_json,
       headers: { 'Content-Type' => 'application/json' }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

Then('I should receive a JWT token') do
  expect(@response_body[:data][:token]).not_to be_nil
  @auth_token = @response_body[:data][:token]
end

Then('I should be logged in as a patient') do
  expect(@response_body[:data][:user][:role]).to eq('PATIENT')
  @current_user = User.find(@response_body[:data][:user][:id])
  expect(@current_user).to be_patient
end

Given('I am registered and logged in as a patient') do
  user = User.create!(
    full_name: 'Test Patient',
    email: "patient_#{SecureRandom.hex(4)}@example.com",
    password: 'Password123!',
    password_confirmation: 'Password123!',
    role: 'PATIENT'
  )
  
  @current_user = user
  @current_patient = Patient.create!(
    user: user,
    phone: '555-0100',
    date_of_birth: '1990-01-01'
  )
  
  @auth_token = JwtConfig.encode(user_id: user.id)
end

Given('I am registered and logged in as a doctor {string}') do |doctor_name|
  specialty = Specialty.first || Specialty.create!(name: 'General Medicine', description: 'General practice')
  user = User.create!(
    full_name: doctor_name,
    email: "#{doctor_name.parameterize}@hospital.com",
    password: 'Password123!',
    password_confirmation: 'Password123!',
    role: 'DOCTOR'
  )
  
  @current_user = user
  @current_doctor = Doctor.create!(
    user: user,
    specialty: specialty,
    room_number: '100'
  )
  
  @auth_token = JwtConfig.encode(user_id: user.id)
end

Given('I am registered and logged in as an admin') do
  user = User.create!(
    full_name: 'Admin User',
    email: "admin_#{SecureRandom.hex(4)}@hospital.com",
    password: 'Password123!',
    password_confirmation: 'Password123!',
    role: 'ADMIN'
  )
  
  @current_user = user
  @auth_token = JwtConfig.encode(user_id: user.id)
end

# Specialty steps
When('I request the list of specialties') do
  get '/api/v1/specialties',
      headers: { 'Authorization' => "Bearer #{@auth_token}" }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

Then('I should see {int} specialties') do |count|
  expect(@response_body[:data].length).to eq(count)
end

Then('I should see {string} in the specialties list') do |specialty_name|
  specialty_names = @response_body[:data].map { |s| s[:name] }
  expect(specialty_names).to include(specialty_name)
end

# Doctor steps
When('I request available doctors for {string}') do |specialty_name|
  specialty = Specialty.find_by(name: specialty_name)
  
  get "/api/v1/doctors?specialty_id=#{specialty.id}",
      headers: { 'Authorization' => "Bearer #{@auth_token}" }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

Then('I should see {string} in the doctors list') do |doctor_name|
  doctor_names = @response_body[:data].map { |d| d[:user][:full_name] }
  expect(doctor_names).to include(doctor_name)
end

# Appointment booking steps
When('I book an appointment with {string} for tomorrow at {int}:{int} AM with notes {string}') do |doctor_name, hour, minute, notes|
  doctor = Doctor.joins(:user).find_by(users: { full_name: doctor_name })
  scheduled_time = (Date.tomorrow + hour.hours + minute.minutes).change(sec: 0)
  
  @appointment_data = {
    appointment: {
      doctor_id: doctor.id,
      scheduled_at: scheduled_time.iso8601,
      notes: notes
    }
  }
  
  post '/api/v1/appointments',
       params: @appointment_data.to_json,
       headers: { 
         'Authorization' => "Bearer #{@auth_token}",
         'Content-Type' => 'application/json'
       }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
  @created_appointment = Appointment.find(@response_body[:data][:id]) if last_response.successful?
end

When('I try to book an appointment with {string} for tomorrow at {int}:{int} AM') do |doctor_name, hour, minute|
  doctor = Doctor.joins(:user).find_by(users: { full_name: doctor_name })
  scheduled_time = (Date.tomorrow + hour.hours + minute.minutes).change(sec: 0)
  
  post '/api/v1/appointments',
       params: {
         appointment: {
           doctor_id: doctor.id,
           scheduled_at: scheduled_time.iso8601,
           notes: 'Test appointment'
         }
       }.to_json,
       headers: { 
         'Authorization' => "Bearer #{@auth_token}",
         'Content-Type' => 'application/json'
       }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

Then('the appointment should be created successfully') do
  expect(last_response).to be_successful
  expect(@response_body[:data][:id]).not_to be_nil
end

Then('the appointment status should be {string}') do |status|
  if @created_appointment
    @created_appointment.reload
    expect(@created_appointment.status).to eq(status)
  else
    expect(@response_body[:data][:status]).to eq(status)
  end
end

Then('the appointment should be scheduled for tomorrow at {int}:{int} AM') do |hour, minute|
  expected_time = (Date.tomorrow + hour.hours + minute.minutes).change(sec: 0)
  actual_time = Time.parse(@response_body[:data][:scheduled_at])
  expect(actual_time.to_i).to eq(expected_time.to_i)
end

Then('the appointment notes should be {string}') do |notes|
  expect(@response_body[:data][:notes]).to eq(notes)
end

Then('the appointment creation should fail') do
  expect(last_response.status).to eq(422)
end

Then('I should see an error message {string}') do |error_message|
  errors = @response_body[:errors]
  expect(errors.join(' ')).to match(/#{error_message}/i)
end

# Viewing appointments steps
Given('I have the following appointments:') do |table|
  table.hashes.each do |row|
    doctor = Doctor.joins(:user).find_by(users: { full_name: row['doctor_name'] })
    scheduled_at = parse_relative_time(row['scheduled_at'])
    
    Appointment.create!(
      doctor: doctor,
      patient: @current_patient,
      scheduled_at: scheduled_at,
      status: row['status'],
      notes: row['notes']
    )
  end
end

Given('I have a pending appointment with {string} for tomorrow at {int}:{int} AM') do |doctor_name, hour, minute|
  doctor = Doctor.joins(:user).find_by(users: { full_name: doctor_name })
  scheduled_time = (Date.tomorrow + hour.hours + minute.minutes).change(sec: 0)
  
  @current_appointment = Appointment.create!(
    doctor: doctor,
    patient: @current_patient,
    scheduled_at: scheduled_time,
    status: 'PENDING',
    notes: 'Test appointment'
  )
end

Given('{string} has a confirmed appointment tomorrow at {int}:{int} AM with another patient') do |doctor_name, hour, minute|
  doctor = Doctor.joins(:user).find_by(users: { full_name: doctor_name })
  other_patient = Patient.create!(
    user: User.create!(
      full_name: 'Other Patient',
      email: "other_#{SecureRandom.hex(4)}@example.com",
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'PATIENT'
    ),
    phone: '555-9999',
    date_of_birth: '1985-01-01'
  )
  
  scheduled_time = (Date.tomorrow + hour.hours + minute.minutes).change(sec: 0)
  
  Appointment.create!(
    doctor: doctor,
    patient: other_patient,
    scheduled_at: scheduled_time,
    status: 'CONFIRMED',
    notes: 'Existing appointment'
  )
end

Given('another patient has an appointment with {string}') do |doctor_name|
  doctor = Doctor.joins(:user).find_by(users: { full_name: doctor_name })
  other_patient = Patient.create!(
    user: User.create!(
      full_name: 'Other Patient',
      email: "other_#{SecureRandom.hex(4)}@example.com",
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'PATIENT'
    ),
    phone: '555-8888',
    date_of_birth: '1992-03-15'
  )
  
  @other_appointment = Appointment.create!(
    doctor: doctor,
    patient: other_patient,
    scheduled_at: 2.days.from_now,
    status: 'PENDING',
    notes: 'Other patient appointment'
  )
end

Given('there are {int} appointments scheduled with me') do |count|
  patient = Patient.create!(
    user: User.create!(
      full_name: 'Test Patient',
      email: "patient_#{SecureRandom.hex(4)}@example.com",
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'PATIENT'
    ),
    phone: '555-7777',
    date_of_birth: '1988-06-20'
  )
  
  count.times do |i|
    Appointment.create!(
      doctor: @current_doctor,
      patient: patient,
      scheduled_at: (i + 2).days.from_now.change(hour: 10, min: 0),
      status: 'PENDING',
      notes: "Appointment #{i + 1}"
    )
  end
end

Given('there is a pending appointment with me for tomorrow at {int}:{int} AM') do |hour, minute|
  patient = Patient.create!(
    user: User.create!(
      full_name: 'Test Patient',
      email: "patient_#{SecureRandom.hex(4)}@example.com",
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'PATIENT'
    ),
    phone: '555-6666',
    date_of_birth: '1991-08-10'
  )
  
  scheduled_time = (Date.tomorrow + hour.hours + minute.minutes).change(sec: 0)
  
  @current_appointment = Appointment.create!(
    doctor: @current_doctor,
    patient: patient,
    scheduled_at: scheduled_time,
    status: 'PENDING',
    notes: 'Pending appointment'
  )
end

Given('there are {int} total appointments in the system') do |count|
  doctor = Doctor.first || Doctor.create!(
    user: User.create!(
      full_name: 'Test Doctor',
      email: "doctor_#{SecureRandom.hex(4)}@hospital.com",
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'DOCTOR'
    ),
    specialty: Specialty.first || Specialty.create!(name: 'General', description: 'General practice'),
    room_number: '999'
  )
  
  count.times do |i|
    patient = Patient.create!(
      user: User.create!(
        full_name: "Patient #{i}",
        email: "patient_#{i}_#{SecureRandom.hex(4)}@example.com",
        password: 'Password123!',
        password_confirmation: 'Password123!',
        role: 'PATIENT'
      ),
      phone: "555-#{1000 + i}",
      date_of_birth: '1990-01-01'
    )
    
    Appointment.create!(
      doctor: doctor,
      patient: patient,
      scheduled_at: (i + 2).days.from_now.change(hour: 10, min: 0),
      status: ['PENDING', 'CONFIRMED', 'CANCELLED'].sample,
      notes: "Appointment #{i + 1}"
    )
  end
end

Given('there are appointments scheduled for tomorrow:') do |table|
  table.hashes.each do |row|
    doctor = Doctor.joins(:user).find_by(users: { full_name: row['doctor_name'] })
    patient = Patient.create!(
      user: User.create!(
        full_name: "Patient #{SecureRandom.hex(4)}",
        email: "patient_#{SecureRandom.hex(4)}@example.com",
        password: 'Password123!',
        password_confirmation: 'Password123!',
        role: 'PATIENT'
      ),
      phone: "555-#{rand(1000..9999)}",
      date_of_birth: '1990-01-01'
    )
    
    Appointment.create!(
      doctor: doctor,
      patient: patient,
      scheduled_at: Date.tomorrow.to_time.change(hour: 10, min: 0),
      status: row['status'],
      notes: 'Test appointment'
    )
  end
end

When('I request my appointments') do
  get '/api/v1/appointments',
      headers: { 'Authorization' => "Bearer #{@auth_token}" }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

When('I request all appointments') do
  get '/api/v1/appointments',
      headers: { 'Authorization' => "Bearer #{@auth_token}" }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

When('I try to view that appointment') do
  get "/api/v1/appointments/#{@other_appointment.id}",
      headers: { 'Authorization' => "Bearer #{@auth_token}" }
end

Then('I should see {int} appointments') do |count|
  expect(@response_body[:data].length).to eq(count)
end

Then('I should see an appointment with {string} at {string}') do |doctor_name, time_str|
  appointments = @response_body[:data]
  matching = appointments.find do |appt|
    appt[:doctor][:user][:full_name] == doctor_name
  end
  expect(matching).not_to be_nil
end

Then('all appointments should be assigned to me') do
  appointments = @response_body[:data]
  appointments.each do |appt|
    expect(appt[:doctor][:id]).to eq(@current_doctor.id)
  end
end

Then('I should receive a forbidden response') do
  expect(last_response.status).to eq(403)
end

# Appointment actions
When('I cancel the appointment') do
  patch "/api/v1/appointments/#{@current_appointment.id}",
        params: { appointment: { status: 'CANCELLED' } }.to_json,
        headers: { 
          'Authorization' => "Bearer #{@auth_token}",
          'Content-Type' => 'application/json'
        }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

When('I confirm the appointment') do
  patch "/api/v1/appointments/#{@current_appointment.id}",
        params: { appointment: { status: 'CONFIRMED' } }.to_json,
        headers: { 
          'Authorization' => "Bearer #{@auth_token}",
          'Content-Type' => 'application/json'
        }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

# Reports steps
When('I request the daily summary for tomorrow') do
  get "/api/v1/reports/daily_summary?date=#{Date.tomorrow}",
      headers: { 'Authorization' => "Bearer #{@auth_token}" }
  
  @response_body = JSON.parse(last_response.body, symbolize_names: true)
end

Then('I should see {int} total appointments') do |count|
  expect(@response_body[:data][:total_appointments]).to eq(count)
end

Then('I should see {int} confirmed appointments') do |count|
  expect(@response_body[:data][:confirmed_count]).to eq(count)
end

Then('I should see {int} pending appointment') do |count|
  expect(@response_body[:data][:pending_count]).to eq(count)
end

Then('I should see {int} cancelled appointment') do |count|
  expect(@response_body[:data][:cancelled_count]).to eq(count)
end

Then('I should see breakdown by specialty') do
  expect(@response_body[:data][:by_specialty]).to be_an(Array)
  expect(@response_body[:data][:by_specialty]).not_to be_empty
end

Then('I should see breakdown by doctor') do
  expect(@response_body[:data][:by_doctor]).to be_an(Array)
  expect(@response_body[:data][:by_doctor]).not_to be_empty
end

# Helper method
def parse_relative_time(time_str)
  case time_str
  when /(\d+) days? from now at (\d+):(\d+)/
    days = $1.to_i
    hour = $2.to_i
    minute = $3.to_i
    (Date.today + days.days).to_time.change(hour: hour, min: minute, sec: 0)
  else
    Time.parse(time_str)
  end
end
