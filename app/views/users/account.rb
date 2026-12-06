# typed: strict
# frozen_string_literal: true

# The account page: a sidebar with account actions and one section of the user's records.
class Views::Users::Account < Views::Base
  #: (
  #|   user: ::User,
  #|   section: String,
  #|   ?orders: Enumerable[::Order],
  #|   ?subscriptions: Enumerable[::Subscription],
  #|   ?saved_payment_methods: Enumerable[::SavedPaymentMethod]
  #| ) -> void
  def initialize(user:, section:, orders: [], subscriptions: [], saved_payment_methods: [])
    @user = user
    @section = section
    @orders = orders
    @subscriptions = subscriptions
    @saved_payment_methods = saved_payment_methods
  end

  #: -> void
  def view_template
    turbo_stream_from @user
    div(class: 'row') do
      div(class: 'col-lg-3 mb-4') { sidebar }
      div(class: 'col-lg-9') { content }
    end
  end

  private

  #: -> void
  def sidebar
    div(class: 'list-group') do
      section_link 'Orders', 'orders'
      section_link 'Subscriptions', 'subscriptions'
      section_link 'Saved Payment Methods', 'saved_payment_methods'
      button_to 'Edit Account', edit_user_registration_path,
                method: :get, class: 'list-group-item list-group-item-action'
      button_to 'Logout', destroy_user_session_path,
                method: :delete, class: 'list-group-item list-group-item-action text-danger'
      button_to 'Delete Account', user_registration_path,
                method: :delete, class: 'list-group-item list-group-item-action text-danger'
      subscription_status
    end
  end

  #: (String, String) -> void
  def section_link(label, section)
    a(
      class: 'list-group-item list-group-item-action',
      data:  { turbo_frame: 'account_content' },
      href:  account_path(section:),
    ) { label }
  end

  #: -> void
  def subscription_status
    div(class: 'mt-4 p-4 border rounded bg-light text-center') do
      h5(class: 'mb-2', style: 'color: #9B111E;') { 'Membership' }
      if @user.active_or_pending_subscription?
        p(class: 'mb-2 text-muted') { 'You have an active Membership subscription!' }
      else
        p(class: 'mb-2 text-muted') { strong { '$4.99 / month' } }
        p(class: 'mb-4 text-muted') { 'Gain access to exclusive products and membership only discounts!!!' }
        button_to 'Subscribe to Membership', new_subscription_path,
                  method: :get, class: 'btn btn-primary btn-sm px-4'
      end
    end
  end

  #: -> void
  def content
    case @section
    when 'orders' then orders_section
    when 'subscriptions' then subscriptions_section
    when 'saved_payment_methods' then saved_payment_methods_section
    end
  end

  #: -> void
  def orders_section
    history_section('Your Orders', @orders, empty: 'You have no orders yet.') do |order|
      a(href: order_path(order), class: 'text-decoration-none text-reset') do
        render Components::OrderCard.new(order:)
      end
    end
  end

  #: -> void
  def subscriptions_section
    heading = proc do
      div(class: 'd-flex justify-content-between') do
        h4 { 'Your Subscriptions' }
        auto_renew_toggle
      end
    end
    history_section(heading, @subscriptions, empty: 'You have no subscriptions yet.') do |subscription|
      a(href: subscription_path(subscription), class: 'text-decoration-none text-reset') do
        render Components::SubscriptionCard.new(subscription:)
      end
    end
  end

  #: -> void
  def saved_payment_methods_section
    history_section('Your Saved Payment Methods', @saved_payment_methods, empty: 'You have no Saved Payment Methods yet.') do |saved_method|
      a(href: saved_payment_method_path(saved_method), class: 'text-decoration-none text-reset') do
        render Components::SavedPaymentMethodCard.new(saved_payment_method: saved_method)
      end
    end
  end

  # Lists records as cards, or says there are none.
  # @param heading is either the text of the section's heading or a proc that renders it
  #: [R] (String | ^-> void, Enumerable[R], empty: String) { (R) -> void } -> void
  def history_section(heading, records, empty:, &)
    div(id: 'order-history-section') do
      heading.is_a?(String) ? h4 { heading } : heading.call
      if records.any?
        records.each do |record|
          div(class: 'mb-4') { yield record }
        end
      else
        p { empty }
      end
    end
  end

  #: -> void
  def auto_renew_toggle
    can_toggle = @user.can_toggle_auto_renew?
    controller = Components::AutoRenewToggleController
    render controller.new(url: toggle_auto_renew_user_path(@user)) do
      div(class: 'form-check form-switch') do
        input(
          data:     controller.toggle_on('change'),
          class:    'form-check-input',
          type:     'checkbox',
          role:     'switch',
          id:       'auto-renew',
          disabled: !can_toggle,
          checked:  @user.auto_renew,
        )
        label(class: 'auto-renew', for: 'auto-renew') do
          plain 'Auto-Renew'
          unless can_toggle
            whitespace
            i(
              class: 'bi bi-info-circle text-muted',
              data:  { bs_toggle: 'tooltip', bs_placement: 'right' },
              title: 'Primary Saved Payment Method and previously purchased Subscription is required to enable Auto-Renew functionality',
            )
          end
        end
      end
    end
  end
end
