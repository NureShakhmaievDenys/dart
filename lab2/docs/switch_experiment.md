# Експеримент з вичерпністю switch

У `TrainingMode` уже є чотири підтипи: `RunningMode`, `SwimmingMode`,
`CyclingMode` і `GeneralMode`. Вираз `describeMode` не має `default`, тому
компілятор перевіряє всі можливі підтипи sealed-класу.

Для експерименту можна тимчасово додати:

```dart
final class SkiingMode extends TrainingMode {
  const SkiingMode() : super('лижний спорт', 9.0);
}
```

Після цього `dart analyze` повідомляє, що switch-вираз не охоплює
`SkiingMode`. Після додавання відповідної гілки помилка зникає. Це захищає
код від пропущеної логіки під час розширення ієрархії.
