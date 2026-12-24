<template>
  <div class="potion-card">
    <div class="potion-visual">
      <div class="potion-image">
        <!-- Вставляется найденная картинка -->
        <img
          v-if="getPotionImage(colorValue)"
          :src="getPotionImage(colorValue)"
          :alt="potion.name"
        />
      </div>

      <span class="rarity">Редкость: {{ potion.rarity }}</span>
    </div>

    <div class="potion-info">
      <div class="potion-heading">
        <h3>{{ potion.name }}</h3>
      </div>

      <p class="potion-effect">{{ effectValue }}</p>

      <div class="potion-stats">
        <p>Сила: {{ strengthValue }}%</p>
        <p>Длительность: {{ formatDuration(durationValue) }}</p>
        <p>
          Побочный эффект:
          {{ potion.sideEffect || 'Отсутствует' }}
        </p>
      </div>

      <div class="potion-footer">
        <span>Цена: {{ priceValue }} монет</span>
        <span>#{{ potion.tokenId }}</span>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed } from 'vue'
import { getPotionImage } from '../utils/potionImages'
import '../assets/PotionCard.css'

// PotionCard - шаблон, он не знает какое зелье показывать
// Родитель с помощью пропса передает объект для отображения
const props = defineProps({
  potion: {
    type: Object,
    required: true
  }
})

// Поля контракта с fallback на старый локальный формат данных
const colorValue = computed(() => props.potion.colorId ?? props.potion.color)
const effectValue = computed(() => props.potion.effect ?? props.potion.mainEffect ?? '')
const strengthValue = computed(() => Number(props.potion.power ?? props.potion.strength ?? 0))
const durationValue = computed(() => Number(props.potion.durationSec ?? props.potion.duration ?? 0))
const priceValue = computed(() => Number(props.potion.listingPrice ?? props.potion.price ?? 0))

const formatDuration = (seconds) => {
  const safeSeconds = Number(seconds) || 0
  const minutes = Math.floor(safeSeconds / 60)
  const remainingSeconds = safeSeconds % 60

  if (remainingSeconds === 0) {
    return `${minutes} мин.`
  }

  return `${minutes} мин. ${remainingSeconds} сек.`
}
</script>

