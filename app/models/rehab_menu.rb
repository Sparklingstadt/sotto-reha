class RehabMenu < ApplicationRecord
  DURATIONS = 1..120
  LOAD_WEIGHTS = { "light" => 1, "standard" => 2, "complex" => 3 }.freeze

  DEFAULTS = [
    { name: "深呼吸と姿勢リセット", description: "椅子に座り、ゆっくり呼吸しながら姿勢を整えます。", intensity: "light", duration: 3 },
    { name: "足首の曲げ伸ばし", description: "無理のない範囲で足首を前後に動かします。", intensity: "light", duration: 5 },
    { name: "肩まわりのストレッチ", description: "呼吸を止めず、肩をゆっくり回します。", intensity: "light", duration: 5 },
    { name: "椅子からの立ち座り", description: "安定した椅子を使い、ゆっくり立ち座りします。", intensity: "standard", duration: 8 },
    { name: "ゆっくり室内歩行", description: "安全な場所で自分のペースを保って歩きます。", intensity: "standard", duration: 10 },
    { name: "タオルを使った上肢運動", description: "タオルを両手で持ち、肩の可動域を意識します。", intensity: "standard", duration: 8 },
    { name: "バランス＋方向転換", description: "支えを確保し、重心移動と方向転換を組み合わせます。", intensity: "complex", duration: 12 },
    { name: "立ち座り＋足踏みセット", description: "立ち座りとその場足踏みを休憩を挟みながら行います。", intensity: "complex", duration: 15 },
    { name: "複合ストレッチ", description: "呼吸・上肢・下肢の動きを順番に組み合わせます。", intensity: "complex", duration: 12 }
  ].freeze

  belongs_to :user

  enum :intensity, { light: "light", standard: "standard", complex: "complex" }, validate: true

  normalizes :name, :description, with: ->(text) { text.gsub("\r\n", "\n").strip }

  validates :name, presence: true, length: { maximum: 60 }, uniqueness: { scope: :user_id }
  validates :description, length: { maximum: 180 }
  validates :duration, inclusion: { in: DURATIONS }

  def exercise_load
    duration * LOAD_WEIGHTS.fetch(intensity)
  end
end
