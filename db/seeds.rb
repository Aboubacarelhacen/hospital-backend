# frozen_string_literal: true

# Clear existing data (in development only)
if Rails.env.development?
  puts "Clearing existing data..."
  Appointment.destroy_all
  Doctor.destroy_all
  Patient.destroy_all
  Specialty.destroy_all
  User.destroy_all
end

puts "Seeding database..."

# Create Admin User
puts "Creating admin user..."
admin = User.create!(
  full_name: "Admin User",
  email: "admin@hospital.com",
  password: "Admin123!",
  password_confirmation: "Admin123!",
  role: "ADMIN"
)
puts "✓ Admin created: #{admin.email}"

# Create Specialties
puts "\nCreating specialties..."
specialties_data = [
  { name: "Kardiyoloji", description: "Kalp ve damar sistemi bakımı" },
  { name: "Dermatoloji", description: "Cilt, saç ve tırnak tedavisi" },
  { name: "Pediatri", description: "Bebek, çocuk ve ergen sağlığı" },
  { name: "Ortopedi", description: "Kas ve iskelet sistemi tedavisi" },
  { name: "Nöroloji", description: "Sinir sistemi hastalıkları tedavisi" },
  { name: "Göz Hastalıkları", description: "Göz sağlığı ve tedavisi" },
  { name: "Kulak Burun Boğaz", description: "KBB hastalıkları tedavisi" },
  { name: "İç Hastalıkları", description: "Genel iç hastalıklar ve kronik rahatsızlıklar" }
]

specialties = specialties_data.map do |data|
  specialty = Specialty.create!(data)
  puts "✓ Created specialty: #{specialty.name}"
  specialty
end

# Create Doctors
puts "\nCreating doctors..."
doctors_data = [
  # Kardiyoloji
  { full_name: "Dr. Mehmet Yılmaz", email: "dr.yilmaz@hospital.com", specialty: specialties[0], room_number: "101" },
  { full_name: "Dr. Ayşe Kaya", email: "dr.kaya@hospital.com", specialty: specialties[0], room_number: "102" },
  { full_name: "Dr. Ahmet Demir", email: "dr.demir@hospital.com", specialty: specialties[0], room_number: "103" },
  
  # Dermatoloji
  { full_name: "Dr. Fatma Şahin", email: "dr.sahin@hospital.com", specialty: specialties[1], room_number: "201" },
  { full_name: "Dr. Mustafa Çelik", email: "dr.celik@hospital.com", specialty: specialties[1], room_number: "202" },
  
  # Pediatri
  { full_name: "Dr. Zeynep Yıldız", email: "dr.yildiz@hospital.com", specialty: specialties[2], room_number: "301" },
  { full_name: "Dr. Ali Aksoy", email: "dr.aksoy@hospital.com", specialty: specialties[2], room_number: "302" },
  { full_name: "Dr. Elif Öztürk", email: "dr.ozturk@hospital.com", specialty: specialties[2], room_number: "303" },
  
  # Ortopedi
  { full_name: "Dr. Hüseyin Aydın", email: "dr.aydin@hospital.com", specialty: specialties[3], room_number: "401" },
  { full_name: "Dr. Selin Arslan", email: "dr.arslan@hospital.com", specialty: specialties[3], room_number: "402" },
  
  # Nöroloji
  { full_name: "Dr. Can Özkan", email: "dr.ozkan@hospital.com", specialty: specialties[4], room_number: "501" },
  { full_name: "Dr. Deniz Kara", email: "dr.kara@hospital.com", specialty: specialties[4], room_number: "502" },
  
  # Göz Hastalıkları
  { full_name: "Dr. Emre Polat", email: "dr.polat@hospital.com", specialty: specialties[5], room_number: "601" },
  { full_name: "Dr. Tuğba Şen", email: "dr.sen@hospital.com", specialty: specialties[5], room_number: "602" },
  
  # Kulak Burun Boğaz
  { full_name: "Dr. Murat Kurt", email: "dr.kurt@hospital.com", specialty: specialties[6], room_number: "701" },
  { full_name: "Dr. Burcu Yıldırım", email: "dr.yildirim@hospital.com", specialty: specialties[6], room_number: "702" },
  
  # İç Hastalıkları
  { full_name: "Dr. Kemal Güneş", email: "dr.gunes@hospital.com", specialty: specialties[7], room_number: "801" },
  { full_name: "Dr. Aylin Erdoğan", email: "dr.erdogan@hospital.com", specialty: specialties[7], room_number: "802" }
]

doctors = doctors_data.map do |data|
  user = User.create!(
    full_name: data[:full_name],
    email: data[:email],
    password: "Doctor123!",
    password_confirmation: "Doctor123!",
    role: "DOCTOR"
  )
  
  doctor = Doctor.create!(
    user: user,
    specialty: data[:specialty],
    room_number: data[:room_number]
  )
  
  puts "✓ Created doctor: #{doctor.user.full_name} (#{doctor.specialty.name}, Room #{doctor.room_number})"
  doctor
end

# Create Patients
puts "\nCreating patients..."
patients = []

20.times do |i|
  user = User.create!(
    full_name: Faker::Name.name,
    email: "patient#{i + 1}@example.com",
    password: "Patient123!",
    password_confirmation: "Patient123!",
    role: "PATIENT"
  )
  
  patient = Patient.create!(
    user: user,
    phone: Faker::PhoneNumber.phone_number,
    date_of_birth: Faker::Date.birthday(min_age: 18, max_age: 80)
  )
  
  patients << patient
  puts "✓ Created patient #{i + 1}: #{patient.user.full_name}"
end

# Create Appointments
puts "\nCreating appointments..."

# Helper to generate future appointment times
def generate_appointment_time(days_from_now, hour)
  (Date.today + days_from_now.days).to_time.change(hour: hour, min: 0, sec: 0)
end

# Create diverse appointments
appointments_config = [
  # Tomorrow's appointments
  { days: 1, hour: 9, doctor: 0, patient: 0, status: 'CONFIRMED', notes: 'Yıllık kontrol' },
  { days: 1, hour: 10, doctor: 0, patient: 1, status: 'CONFIRMED', notes: 'Takip muayenesi' },
  { days: 1, hour: 11, doctor: 1, patient: 2, status: 'PENDING', notes: 'İlk ziyaret' },
  { days: 1, hour: 14, doctor: 3, patient: 3, status: 'CONFIRMED', notes: 'Cilt muayenesi' },
  { days: 1, hour: 15, doctor: 3, patient: 4, status: 'CANCELLED', notes: 'Döküntü tedavisi' },
  
  # Day after tomorrow
  { days: 2, hour: 9, doctor: 4, patient: 5, status: 'CONFIRMED', notes: 'Dermatoloji konsültasyonu' },
  { days: 2, hour: 10, doctor: 5, patient: 6, status: 'PENDING', notes: 'Çocuk sağlık kontrolü' },
  { days: 2, hour: 11, doctor: 6, patient: 7, status: 'CONFIRMED', notes: 'Aşı randevusu' },
  { days: 2, hour: 14, doctor: 7, patient: 8, status: 'PENDING', notes: 'Pediatri kontrolü' },
  { days: 2, hour: 15, doctor: 7, patient: 9, status: 'CONFIRMED', notes: 'Gelişim değerlendirmesi' },
  
  # 3 days from now
  { days: 3, hour: 9, doctor: 8, patient: 10, status: 'CONFIRMED', notes: 'Eklem ağrısı muayenesi' },
  { days: 3, hour: 10, doctor: 9, patient: 11, status: 'PENDING', notes: 'Spor yaralanması' },
  { days: 3, hour: 11, doctor: 9, patient: 12, status: 'CONFIRMED', notes: 'Ameliyat sonrası kontrol' },
  { days: 3, hour: 14, doctor: 10, patient: 13, status: 'PENDING', notes: 'Nörolojik muayene' },
  { days: 3, hour: 15, doctor: 11, patient: 14, status: 'CANCELLED', notes: 'Baş ağrısı değerlendirmesi' },
  
  # 4 days from now
  { days: 4, hour: 9, doctor: 11, patient: 15, status: 'CONFIRMED', notes: 'Sinir rahatsızlığı kontrolü' },
  { days: 4, hour: 10, doctor: 2, patient: 16, status: 'PENDING', notes: 'Kalp sağlığı taraması' },
  { days: 4, hour: 11, doctor: 2, patient: 17, status: 'CONFIRMED', notes: 'Tansiyon takibi' },
  { days: 4, hour: 14, doctor: 12, patient: 18, status: 'PENDING', notes: 'Göz muayenesi' },
  { days: 4, hour: 15, doctor: 13, patient: 19, status: 'CONFIRMED', notes: 'Göz kontrolü' },
  
  # 5 days from now
  { days: 5, hour: 9, doctor: 14, patient: 0, status: 'PENDING', notes: 'KBB muayenesi' },
  { days: 5, hour: 10, doctor: 15, patient: 1, status: 'CONFIRMED', notes: 'Boğaz ağrısı' },
  { days: 5, hour: 11, doctor: 16, patient: 2, status: 'PENDING', notes: 'Genel kontrol' },
  { days: 5, hour: 14, doctor: 17, patient: 3, status: 'CONFIRMED', notes: 'İç hastalıkları kontrolü' },
  { days: 5, hour: 15, doctor: 10, patient: 4, status: 'CANCELLED', notes: 'Migren konsültasyonu' },
  
  # 1 week from now
  { days: 7, hour: 9, doctor: 1, patient: 5, status: 'PENDING', notes: 'Kardiyoloji kontrolü' },
  { days: 7, hour: 10, doctor: 0, patient: 6, status: 'CONFIRMED', notes: 'Kalp stres testi' },
  { days: 7, hour: 11, doctor: 4, patient: 7, status: 'PENDING', notes: 'Cilt taraması' },
  { days: 7, hour: 14, doctor: 6, patient: 8, status: 'CONFIRMED', notes: 'Çocuk gelişim kontrolü' },
  { days: 7, hour: 15, doctor: 8, patient: 9, status: 'PENDING', notes: 'Ortopedik değerlendirme' }
]

appointments_config.each_with_index do |config, i|
  appointment = Appointment.create!(
    doctor: doctors[config[:doctor]],
    patient: patients[config[:patient]],
    scheduled_at: generate_appointment_time(config[:days], config[:hour]),
    status: config[:status],
    notes: config[:notes]
  )
  
  puts "✓ Created appointment #{i + 1}: #{appointment.patient.user.full_name} with #{appointment.doctor.user.full_name} on #{appointment.scheduled_at.strftime('%Y-%m-%d at %I:%M %p')} (#{appointment.status})"
end

puts "\n" + "="*80
puts "Database seeding completed successfully!"
puts "="*80
puts "\nSummary:"
puts "  • 1 Admin user (admin@hospital.com / Admin123!)"
puts "  • 8 Specialties (Kardiyoloji, Dermatoloji, Pediatri, Ortopedi, Nöroloji, Göz, KBB, İç Hastalıkları)"
puts "  • 18 Turkish Doctors (doctor credentials: Doctor123!)"
puts "  • 20 Patients (patient credentials: Patient123!)"
puts "  • 30 Appointments (mix of PENDING, CONFIRMED, CANCELLED)"
puts "\nYou can now:"
puts "  1. Login as admin: admin@hospital.com / Admin123!"
puts "  2. Login as doctor: dr.yilmaz@hospital.com / Doctor123!"
puts "  3. Login as patient: patient1@example.com / Patient123!"
puts "\nSample Turkish Doctors:"
puts "  • Dr. Mehmet Yılmaz (Kardiyoloji)"
puts "  • Dr. Ayşe Kaya (Kardiyoloji)"
puts "  • Dr. Fatma Şahin (Dermatoloji)"
puts "  • Dr. Zeynep Yıldız (Pediatri)"
puts "\nAPI Base URL: http://localhost:3000/api/v1"
puts "="*80
