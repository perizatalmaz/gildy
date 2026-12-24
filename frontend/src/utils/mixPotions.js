import { effectCombinations, sideEffectCombinations, colorCombinations, sideEffectCoefficients } from "../data/mixingRules";

// Создание общего ключа пары, не зависящего от порядка
function getPairKey(a, b) {
  return [a, b].sort().join("|");
}

// Поиск сочетания по таблице
function findCombination(a, b, combinations) {
  const key = getPairKey(a, b);

  // Перебирает все комбинации 
  // и для каждой строит ключ - сранивает с key
  return combinations.find(
    item => getPairKey(item.a, item.b) === key
  );
}

// Определение редкости по качеству
function getRarity(quality) {
  if (quality < 40) {
    return "Обычная";
  }
  if (quality < 60) {
    return "Редкая";
  }
  if (quality < 80) {
    return "Эпическая";
  }
  return "Легендарная";
}

// Рассчет качетсва по силе и длительности
function calculateQuality(strength, duration) {
  const strengthPart = ((strength - 20) / 70) * 100;
  const durationMinutes = duration / 60;
  const durationPart = ((durationMinutes - 1) / 9) * 100;

  return 0.6 * strengthPart + 0.4 * durationPart;
}

// Создание названия зелья потомка
// Убираются пробелы по краям
// Строка разбивается на массив по пробелу
// Берется первое слово доминанта и второе - другого, склеиваются " "
function createName(dominant, other) {
  const firstWord = dominant.name.trim().split(/\s+/)[0];
  const secondWord = other.name.trim().split(/\s+/)[1];

  return [firstWord, secondWord].filter(Boolean).join(" ");
}

// Смешивание двух зелий. Первый - доминант
export function mixPotions(firstPotion, secondPotion, dominantTokenId) {
  if (!firstPotion || !secondPotion) {
    throw new Error("Для смешивания нужны два зелья.");
  }

  if (firstPotion.tokenId === secondPotion.tokenId) {
    throw new Error("Нельзя смешать зелье само с собой.");
  }

  const dominant =
    firstPotion.tokenId === dominantTokenId
      ? firstPotion
      : secondPotion;

  const other =
    dominant === firstPotion
      ? secondPotion
      : firstPotion;

  // 1. Определение эффекта и бонусов
  const effectRule = findCombination(
    firstPotion.mainEffect,
    secondPotion.mainEffect,
    effectCombinations
  );

  // Если сочетание найдено, берем результат, иначе эффект доминанта
  const mainEffect = effectRule
    ? effectRule.result
    : dominant.mainEffect;

  // Если найдено сочетание, берем из него бонусы, иначе 0
  const strengthBonus = effectRule?.strengthBonus ?? 0;
  const durationBonus = effectRule?.durationBonus ?? 0;

  // 2. Расчет силы
  const strength = Math.min(90, Math.max(20, Math.round(
    0.6 * dominant.strength +
    0.4 * other.strength +
    strengthBonus
  )));

  // 3. Расчет длительности в секундах
  const duration = Math.min(600, Math.max(60, Math.round(
    0.6 * dominant.duration +
    0.4 * other.duration +
    durationBonus
  )));

  // 4. Определение побочного эффекта
  // Если 2 побочки, ищется сочетание, иначе null
  const sideEffectRule =
    firstPotion.sideEffect && secondPotion.sideEffect
      ? findCombination(
          firstPotion.sideEffect,
          secondPotion.sideEffect,
          sideEffectCombinations
        )
      : null;

  let sideEffect;

  // Если сочетания нет/одна побочка/0 побочек
  // Берется побочка селья с силой больше второго
  if (sideEffectRule) {
    sideEffect = sideEffectRule.result;
  } else {
    const stronger =
      firstPotion.strength > secondPotion.strength
        ? firstPotion
        : secondPotion.strength > firstPotion.strength
          ? secondPotion
          : dominant;

    sideEffect = stronger.sideEffect ?? null;
  }

  // 5. Создание названия
  const name = createName(dominant, other);
  
  // 6. Определение цвета по таблице
  const colorRule = findCombination(
    firstPotion.color,
    secondPotion.color,
    colorCombinations
  );

  const color = colorRule
    ? colorRule.result
    : dominant.color;

  if (firstPotion.tokenId !== dominantTokenId && secondPotion.tokenId !== dominantTokenId) {
    throw new Error("Главное зелье не найдено среди выбранных.");
  }

  // 7. Расчет качества и редкости
  const quality = calculateQuality(strength, duration);
  const rarity = getRarity(quality);

  // 8. Расчет цены
  const sideEffectCoefficient =
    sideEffectCoefficients[sideEffect ?? "Отсутствует"] ?? 1;

  const price = Math.round(
    100 * (1 + quality / 100) * sideEffectCoefficient
  );

  return {
    tokenId: null,
    name,
    color,
    mainEffect,
    strength,
    duration,
    sideEffect,
    rarity,
    price,
    parentId1: firstPotion.tokenId,
    parentId2: secondPotion.tokenId,
    quality: Number(quality.toFixed(2))
  };
}
