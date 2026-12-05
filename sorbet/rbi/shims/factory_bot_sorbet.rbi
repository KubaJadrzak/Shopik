# typed: strict

# The gem declares `f` with an RBS comment, which Tapioca does not carry into
# the generated gem RBI. Without this signature `f.user(:create)` is untyped.
module FactoryBot::Sorbet::TestHelpers
  sig { returns(T.class_of(FactoryBot::Sorbet)) }
  def f; end
end
