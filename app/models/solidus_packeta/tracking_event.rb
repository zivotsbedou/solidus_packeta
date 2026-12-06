# frozen_string_literal: true

module SolidusPacketa
  class TrackingEvent
    include ActiveModel::Model
    include ActiveModel::Attributes

    attribute :packet_id, :string
    attribute :status_id, :integer

    def in_custody?
      [2, 3, 4, 5, 6, 7, 12].include?(status_id)
    end
  end
end
