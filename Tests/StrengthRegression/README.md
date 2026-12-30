# 筋トレ日数と筋トレの絵の回帰確認

プロジェクトのルートで実行します。

```sh
xcrun swiftc -module-cache-path .build/ModelTestCache promise_timer/HabitModels.swift promise_timer/PochiWorldModels.swift promise_timer/PochiLifeHabits.swift promise_timer/PochiDailyRoutine.swift promise_timer/PochiPromiseReaction.swift promise_timer/PochiStrengthProgress.swift promise_timer/PochiRoomTheme.swift promise_timer/PochiRoomScenes.swift promise_timer/PochiSpriteGeometry.swift promise_timer/PochiBreedSprites.swift promise_timer/PochiMotionSprites.swift promise_timer/PochiTrainingSprites.swift promise_timer/PochiWorkoutPoses.swift promise_timer/PochiCoat.swift Tests/StrengthRegression/main.swift -o .build/strength-regression
.build/strength-regression
```

筋トレだけの集計、同日重複防止、7日ごとの部屋の開放、休息・記録削除後の日数保持、タイムゾーン変更時の再集計、保存復元、既存の多言語記録を確認します。画像は3犬種を生成し、普段の40コマが変わらないこと、筋トレの20コマが途切れず接地していること、毛色適用後の寸法も確認します。
