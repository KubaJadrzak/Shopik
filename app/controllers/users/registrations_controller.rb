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
    render Views::Devise::Registrations::Edit.new(resource:)
  end

  #: -> void
  def create
    super do |resource|
      next if resource.errors.empty?

      return render Views::Devise::Registrations::New.new(resource:), status: Devise.responder.error_status
    end
  end

  #: -> void
  def update
    super do |resource|
      next if resource.errors.empty?

      return render Views::Devise::Registrations::Edit.new(resource:), status: Devise.responder.error_status
    end
  end

  #: -> void
  def destroy
    if !discard_unfinished_payments
      redirect_to account_path, alert: 'One of your payments is still being processed, so your account is still here. Please try again in a few minutes!'
    elsif resource.orders.includes(:payments, :returns).any?(&:awaiting_delivery_or_refund?)
      redirect_to account_path, alert: 'Some of your orders are still on their way or being refunded, so your account is still here. Please try again once they are done!'
    elsif !delete_saved_cards
      redirect_to account_path, alert: 'We could not delete your Saved Cards, so your account is still here. Please try again!'
    else
      super
    end
  end

  private

  # @override(allow_incompatible: :visibility)
  #: (::User) -> String
  def after_update_path_for(_resource) = account_path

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
