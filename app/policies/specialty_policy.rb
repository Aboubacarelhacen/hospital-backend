# app/policies/specialty_policy.rb
class SpecialtyPolicy < ApplicationPolicy
  def index?
    true # Anyone can list specialties (even unauthenticated)
  end

  def show?
    true # Anyone can view a specialty
  end

  def create?
    user&.admin? # Only admins can create specialties
  end

  def update?
    user&.admin? # Only admins can update specialties
  end

  def destroy?
    user&.admin? # Only admins can delete specialties
  end

  class Scope < Scope
    def resolve
      scope.all # All specialties are visible to everyone
    end
  end
end
