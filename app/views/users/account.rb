# typed: strict
# frozen_string_literal: true

# The account page: a sidebar with account actions and one section of the user's records.
class Views::Users::Account < Views::Base
  #: (
  #|   user: ::User,
  #|   section: String,
  #|   ?orders: Enumerable[::Order],
  #|   ?cards: Enumerable[::Card]
  #| ) -> void
  def initialize(user:, section:, orders: [], cards: [])
    @user = user
    @section = section
    @orders = orders
    @cards = cards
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
      section_link 'Saved Cards', 'cards'
      button_to 'Edit Account', edit_user_registration_path,
                method: :get, class: 'list-group-item list-group-item-action'
      button_to 'Logout', destroy_user_session_path,
                method: :delete, class: 'list-group-item list-group-item-action text-danger'
      button_to 'Delete Account', user_registration_path,
                method: :delete, class: 'list-group-item list-group-item-action text-danger'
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
  def content
    case @section
    when 'orders' then orders_section
    when 'cards' then cards_section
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
  def cards_section
    history_section('Your Saved Cards', @cards, empty: 'You have no Saved Cards yet.') do |card|
      a(href: card_path(card), class: 'text-decoration-none text-reset') do
        render Components::CardDetails.new(card:)
      end
    end
  end

  # Lists records as cards, or says there are none.
  #: [R] (String, Enumerable[R], empty: String) { (R) -> void } -> void
  def history_section(heading, records, empty:, &)
    div(id: 'order-history-section') do
      h4 { heading }
      if records.any?
        records.each do |record|
          div(class: 'mb-4') { yield record }
        end
      else
        p { empty }
      end
    end
  end
end
