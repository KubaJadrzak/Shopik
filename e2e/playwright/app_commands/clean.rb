# frozen_string_literal: true
# typed: false

VCR.turn_off!
WebMock.disable!

DatabaseCleaner.strategy = :truncation
DatabaseCleaner.clean

CypressOnRails::SmartFactoryWrapper.reload
