# spec/models/specialty_spec.rb
require 'rails_helper'

RSpec.describe Specialty, type: :model do
  describe 'associations' do
    it { should have_many(:doctors).dependent(:restrict_with_error) }
  end

  describe 'validations' do
    subject { build(:specialty) }
    
    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name) }
  end
end
