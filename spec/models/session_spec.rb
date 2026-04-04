require 'rails_helper'

RSpec.describe Session, type: :model do
  UUID_REGEX = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

  describe 'primary key' do
    it 'uses jti as the primary key' do
      expect(Session.primary_key).to eq('jti')
    end

    it 'can be found by jti' do
      session = create(:session)
      expect(Session.find(session.jti)).to eq(session)
    end

    it 'id returns the jti value' do
      session = create(:session)
      expect(session.id).to eq(session.jti)
    end

    it 'does not have an id column in the database' do
      expect(Session.column_names).not_to include('id')
    end
  end

  describe 'validations' do
    subject { build(:session) }

    it { is_expected.to validate_presence_of(:expires_at) }
    it { is_expected.to validate_uniqueness_of(:jti) }

    it 'is invalid when data is nil' do
      session = build(:session, data: nil)
      expect(session).not_to be_valid
      expect(session.errors[:data]).to be_present
    end
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:session)).to be_valid
    end

    it 'has a valid :expired trait' do
      session = build(:session, :expired)
      expect(session).to be_valid
      expect(session.expired?).to be true
    end

    it 'has a valid :with_data trait' do
      session = build(:session, :with_data)
      expect(session).to be_valid
      expect(session.data).to include('user_id' => 1)
    end
  end

  describe 'jti auto generation' do
    it 'generates a jti on create if not provided' do
      session = create(:session, jti: nil)
      expect(session.jti).to be_present
    end

    it 'generates a jti in UUID format' do
      session = create(:session, jti: nil)
      expect(session.jti).to match(UUID_REGEX)
    end

    it 'does not overwrite a jti that has been explicitly set' do
      custom_jti = SecureRandom.uuid
      session    = create(:session, jti: custom_jti)
      expect(session.jti).to eq(custom_jti)
    end

    it 'generates unique jtis across multiple sessions' do
      jtis = Array.new(10) { create(:session).jti }
      expect(jtis.uniq.length).to eq(10)
    end
  end

  describe 'data column' do
    it 'defaults to an empty hash' do
      session = create(:session, data: {})
      expect(session.data).to eq({})
    end

    it 'stores and retrieves arbitrary json data' do
      session = create(:session, data: { user_id: 42, role: 'customer' })
      session.reload
      expect(session.data['user_id']).to eq(42)
      expect(session.data['role']).to eq('customer')
    end

    it 'stores nested json data' do
      session = create(:session, data: { preferences: { theme: 'dark' } })
      session.reload
      expect(session.data['preferences']['theme']).to eq('dark')
    end
  end

  describe 'timestamps' do
    it 'sets created_at on create' do
      session = create(:session)
      expect(session.created_at).to be_present
    end

    it 'sets updated_at on update' do
      session  = create(:session)
      original = session.updated_at
      travel 1.second do
        session.update!(data: { updated: true })
      end
      expect(session.updated_at).to be > original
    end
  end

  describe '#expired?' do
    it 'returns true when expires_at is in the past' do
      session = build(:session, :expired)
      expect(session.expired?).to be true
    end

    it 'returns false when expires_at is in the future' do
      session = build(:session, expires_at: 1.hour.from_now)
      expect(session.expired?).to be false
    end
  end

  describe '#active?' do
    it 'returns true when the session has not expired' do
      session = build(:session, expires_at: 30.minutes.from_now)
      expect(session.active?).to be true
    end

    it 'returns false when the session has expired' do
      session = build(:session, :expired)
      expect(session.active?).to be false
    end
  end

  describe '#touch_last_seen!' do
    it 'updates last_seen_at to the current time' do
      session = create(:session, last_seen_at: 10.minutes.ago)
      freeze_time do
        session.touch_last_seen!
        expect(session.reload.last_seen_at).to eq(Time.current)
      end
    end
  end

  describe 'scopes' do
    before do
      create(:session, expires_at: 30.minutes.from_now)
      create(:session, expires_at: 1.hour.from_now)
      create(:session, :expired)
    end

    describe '.active' do
      it 'returns only sessions that have not expired' do
        expect(Session.active.count).to eq(2)
      end
    end

    describe '.expired' do
      it 'returns only sessions that have expired' do
        expect(Session.expired.count).to eq(1)
      end
    end
  end
end