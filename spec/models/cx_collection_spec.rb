require 'rails_helper'

RSpec.describe CxCollection, type: :model do
  let(:organization) { FactoryBot.create(:organization) }
  let(:user) { FactoryBot.create(:user, organization:) }
  let(:new_user) { FactoryBot.create(:user, organization:) }
  let(:service) { FactoryBot.create(:service, organization:, service_owner_id: user.id) }
  let!(:service_provider) { FactoryBot.create(:service_provider, organization:) }
  let!(:cx_collection) { FactoryBot.create(:cx_collection, organization:, user:, service_provider:, service:) }

  describe '#duplicate!' do
    it 'returns a persisted copy with a renamed title' do
      new_collection = cx_collection.duplicate!(new_user:)
      expect(new_collection.persisted?).to eq(true)
      expect(new_collection.name).to eq("Copy of #{cx_collection.name}")
      expect(new_collection.user).to eq(new_user)
      expect(new_collection.aasm_state).to eq('draft')
    end

    context 'when the copy fails to save' do
      # Simulate a persistence failure the way a real invalid record would.
      before do
        allow_any_instance_of(CxCollection).to receive(:save!).and_raise(
          ActiveRecord::RecordInvalid.new(CxCollection.new)
        )
      end

      it 'raises rather than silently returning an unpersisted copy' do
        expect do
          cx_collection.duplicate!(new_user:)
        end.to raise_error(ActiveRecord::RecordInvalid)
      end

      it 'does not leave an orphaned collection behind' do
        expect do
          begin
            cx_collection.duplicate!(new_user:)
          rescue ActiveRecord::RecordInvalid
            # expected
          end
        end.not_to change(CxCollection, :count)
      end
    end
  end
end
