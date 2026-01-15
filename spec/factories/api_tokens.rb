# frozen_string_literal: true

FactoryBot.define do
  factory :api_token do
    user
    sequence(:name) { |n| "API Token #{n}" }
    expires_at { nil }

    trait :expired do
      expires_at { 1.day.ago }
    end

    trait :expiring_soon do
      expires_at { 1.day.from_now }
    end
  end
end
