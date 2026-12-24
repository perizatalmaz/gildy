import { effectCombinations, sideEffectCombinations } from './mixingRules'

// Сборка всех рецептов из таблиц сочетаний
// Каждый рецепт: id, тип, name, a, b, ранг
function buildRecipes() {
  const all = []

  // Метод массива перебирает каждый элемент и для него вызывает функцию
  effectCombinations.forEach((item) => {
    all.push({
      id: all.length + 1,
      type: 'effect',
      name: item.result,
      a: item.a,
      b: item.b,
      rank: item.rank
    })
  })

  sideEffectCombinations.forEach((item) => {
    all.push({
      id: all.length + 1,
      type: 'sideEffect',
      name: item.result,
      a: item.a,
      b: item.b,
      rank: item.rank
    })
  })

  return all
}

export const recipes = buildRecipes()