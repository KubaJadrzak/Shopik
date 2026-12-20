# frozen_string_literal: true

class Users::RegistrationsController < Devise::RegistrationsController
  def new
    super do |resource|
      return render Views::Devise::Registrations::New.new(resource:)
    end
  end

  def edit
    render Views::Devise::Registrations::Edit.new(resource:, minimum_password_length: @minimum_password_length)
  end

  def create
    build_resource(sign_up_params)

    resource.save
    yield resource if block_given?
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

  def update
    self.resource = resource_class.to_adapter.get!(send(:"current_#{resource_name}").to_key)

    resource_updated = update_resource(resource, account_update_params)
    yield resource if block_given?
    if resource_updated
      flash[:notice] = 'Account updated successfully.'
      bypass_sign_in resource, scope: resource_name if sign_in_after_change_password?
      respond_with resource, location: after_update_path_for
    else
      flash[:alert] = resource.errors.full_messages.join(', ')
      redirect_to edit_user_registration_path
    end
  end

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

  def discard_unfinished_payments
    resource.payments.unfinished.all? do |payment|
      ::Processor::Charge::Discard.new(payment).process
      !payment.unfinished?
    end
  end

  def delete_saved_cards
    resource.cards.find_each.all? do |card|
      ::Processor::Client::Delete.new(card.espago_client_id).process
      card.destroy
    rescue ::Processor::Client::Delete::ClientNotDeleted
      false
    end
  end

  def after_update_path_for
    account_path
  end
end
