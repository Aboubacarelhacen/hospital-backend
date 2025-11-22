class User < ApplicationRecord
  # Password encryption
  has_secure_password

  # Associations
  has_one :patient, dependent: :destroy
  has_one :doctor, dependent: :destroy

  # Validations
  validates :email, presence: true, uniqueness: { case_sensitive: false }, 
            format: { with: /\A[^@\s]+@[^@\s]+\.[^@\s]+\z/, message: 'is invalid' }
  validates :full_name, presence: true
  validates :role, presence: true, inclusion: { in: %w[PATIENT DOCTOR ADMIN] }
  validates :password, length: { minimum: 8 }, if: -> { new_record? || !password.nil? }

  # Callbacks
  before_save :downcase_email

  # Role helper methods
  def patient?
    role == 'PATIENT'
  end

  def doctor?
    role == 'DOCTOR'
  end

  def admin?
    role == 'ADMIN'
  end

  private

  def downcase_email
    self.email = email.downcase if email.present?
  end
end
