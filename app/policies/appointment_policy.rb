# app/policies/appointment_policy.rb
class AppointmentPolicy < ApplicationPolicy
  def index?
    true # Authenticated users can list their own appointments
  end

  def show?
    # Patients see their own appointments
    # Doctors see their assigned appointments
    # Admins see all appointments
    user.admin? || record.patient.user_id == user.id || record.doctor.user_id == user.id
  end

  def create?
    # Patients can create appointments for themselves
    # Admins can create appointments for any patient
    user.patient? || user.admin?
  end

  def update?
    # Patients can update (cancel) their own appointments
    # Doctors can update (confirm/cancel) their assigned appointments
    # Admins can update any appointment
    return true if user.admin?
    return true if user.patient? && record.patient.user_id == user.id
    return true if user.doctor? && record.doctor.user_id == user.id
    false
  end

  def destroy?
    # Patients can delete their own appointments
    # Admins can delete any appointment
    # Doctors cannot delete appointments (they can only cancel them via update)
    return true if user.admin?
    return true if user.patient? && record.patient.user_id == user.id
    false
  end

  class Scope < Scope
    def resolve
      if user.admin?
        scope.all
      elsif user.patient?
        scope.joins(:patient).where(patients: { user_id: user.id })
      elsif user.doctor?
        scope.joins(:doctor).where(doctors: { user_id: user.id })
      else
        scope.none
      end
    end
  end
end
