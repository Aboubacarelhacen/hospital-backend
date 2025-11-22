# app/policies/doctor_policy.rb
class DoctorPolicy < ApplicationPolicy
  def index?
    true # Anyone can list doctors
  end

  def show?
    true # Anyone can view doctor details
  end

  def available?
    true # Anyone can check doctor availability
  end

  def create?
    user&.admin? # Only admins can create doctor accounts
  end

  def update?
    # Doctors can update their own profile, admins can update any
    return true if user&.admin?
    return true if user&.doctor? && record.user_id == user.id
    false
  end

  def destroy?
    user&.admin? # Only admins can delete doctors
  end

  class Scope < Scope
    def resolve
      scope.all # All doctors visible to everyone
    end
  end
end
