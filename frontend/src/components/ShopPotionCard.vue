<template>
  <article class="shop-potion-card">
    <div class="potion-image">
      <!-- Вставляется найденная картинка -->
      <img
        v-if="getPotionImage(potion.color)"
        :src="getPotionImage(potion.color)"
        :alt="potion.name"
      />
    </div>

    <div class="potion-summary">
      <h3>{{ potion.name }}</h3>
      <span class="rarity">Редкость: {{ potion.rarity }}</span>
      <p class="potion-effect">{{ potion.mainEffect }}</p>
    </div>

    <div class="potion-stats">
      <p>Сила: {{ potion.strength }}%</p>
      <p>Длительность: {{ formatDuration(potion.duration) }}</p>
      <p>
        Побочный эффект:
        {{ potion.sideEffect || 'Отсутствует' }}
      </p>
      <div class="potion-footer">
        <span class="potion-price">Цена: {{ potion.price }} монет</span>

        <div class="purchase-controls">
          <div class="quantity-control">
            <button
              class="quantity-button"
              :disabled="quantity === 0"
              @click="quantity--"
            >
              -
            </button>

            <span class="quantity">{{ quantity }}</span>

            <button
              class="quantity-button"
              @click="quantity++"
            >
              +
            </button>
          </div>

          <button
            class="buy-button"
            :disabled="quantity === 0 || isBuying"
            @click="buyPotion"
          >
            {{ isBuying ? 'Подтвердите...' : 'Купить' }}
          </button>
        </div>
      </div>
    </div>
  </article>
</template>

<script setup>
import { getPotionImage } from '../utils/potionImages'
import { ref } from 'vue'
import { mintStarterOnChain } from '../stores/potions'
import '../assets/ShopPotionCard.css'

// 
// Родитель с помощью пропса передает объект для отображения
const props = defineProps({
  potion: {
    type: Object,
    required: true
  }
})

// Механизм событий между дочерним эл-ом и родителем
const emit = defineEmits(['purchased'])

const quantity = ref(0)
const isBuying = ref(false)

async function buyPotion() {
  if (quantity.value === 0 || isBuying.value) return

  const purchasedQuantity = quantity.value
  isBuying.value = true

  try {

    
    // В контракте нет отдельного метода покупки базовых зелий, поэтому минтим выбранное количество
    for (let i = 0; i < purchasedQuantity; i++) {
      await mintStarterOnChain({
        name: props.potion.name,
        colorId: props.potion.colorId ?? props.potion.color ?? 1,
        effect: props.potion.effect ?? props.potion.mainEffect ?? 'Warmth',
        power: Number(props.potion.power ?? props.potion.strength ?? 50),
        durationSec: Number(props.potion.durationSec ?? props.potion.duration ?? 120)
      })
    }

    // Отправляет событие purchased родителю с аргументом purchasedQuantity
    emit('purchased', purchasedQuantity)

    quantity.value = 0
  } finally {
    isBuying.value = false
  }
}

const formatDuration = (seconds) => {
  const minutes = Math.floor(seconds / 60)
  const remainingSeconds = seconds % 60

  if (remainingSeconds === 0) {
    return `${minutes} мин.`
  }

  return `${minutes} мин. ${remainingSeconds} сек.`
}
</script>
