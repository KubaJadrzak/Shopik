# typed: strict
# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  #: -> void
  def new
    super do |resource|
      return render Views::Devise::Registrations::New.new(resource:)
    end
  end

  #: -> void
  def edit
    render Views::Devise::Registrations::Edit.new(resource:, minimum_password_length: Devise.password_length.min)
  end

  #: -> void
  def create
    build_resource(sign_up_params)

    resource.save
    if resource.persisted?
      if resource.active_for_authentication?
        flash[:notice] = 'Welcome! You have signed up successfully.'
        sign_up(resource_name, resource)
        respond_with resource, location: after_sign_up_path_for(resource)
      else
        flash[:notice] = 'You signed up successfully but need to confirm your email address.'
        expire_data_after_sign_in!
        respond_with resource, location: after_inactive_sign_up_path_for(resource)
      end
    else
      render Views::Devise::Registrations::New.new(resource:), status: Devise.responder.error_status
    end
  end

  #: -> void
  def update
    if resource.update_with_password(account_update_params)
      bypass_sign_in resource
      redirect_to account_path, notice: 'Account updated successfully.', status: :see_other
    else
      redirect_to edit_user_registration_path, alert: resource.errors.full_messages.join(', ')
    end
  end

  #: -> void
  def destroy
    if resource.orders.includes(:payments, :returns).any?(&:awaiting_delivery_or_refund?)
      redirect_to account_path, alert: 'Some of your orders are still on their way or being refunded, so your account is still here. Please try again once they are done!'
    elsif !discard_unfinished_payments
      redirect_to account_path, alert: 'One of your payments is still being processed, so your account is still here. Please try again in a few minutes!'
    elsif !delete_saved_cards
      redirect_to account_path, alert: 'We could not delete your Saved Cards, so your account is still here. Please try again!'
    else
      super
    end
  end

  private

  #: -> bool
  def discard_unfinished_payments
    resource.payments.unfinished.all? do |payment|
      ::Processor::Charge::Discard.new(payment).process
      !payment.unfinished?
    end
  end

  #: -> bool
  def delete_saved_cards
    resource.cards.find_each.all? do |card|
      ::Processor::Client::Delete.new(card.espago_client_id).process
      card.destroy
    rescue ::Processor::Client::Delete::ClientNotDeleted
      false
    end
  end
end
