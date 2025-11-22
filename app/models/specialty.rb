class Specialty < ApplicationRecord
  # Associations
  has_many :doctors, dependent: :restrict_with_error

  # Validations
  validates :name, presence: true, uniqueness: true
end
