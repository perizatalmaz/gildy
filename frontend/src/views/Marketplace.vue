<template>
  <main class="marketplace-page">
    <section class="page-heading">
      <h1>Маркетплейс</h1>
      <p>Выберите, где хотите приобрести зелья</p>
    </section>

    <!-- Разделение карточек -->
    <section class="marketplace-options">

      <!-- Внутренний магазин -->
      <router-link to="/shop" class="market-card">
        <div class="market-image shop-image">
        </div>

        <div class="market-info">
          <h2>Магазин зелий</h2>
          <p>
            Приобретате новые зелья и пополняй свою коллекцию.
            Здесь представлены товары игрового магазина.
          </p>
          <span class="market-action">Перейти в магазин</span>
        </div>
      </router-link>

      <!-- Магазин игроков -->
      <router-link to="/player-market" class="market-card">
        <div class="market-image player-market-image">
        </div>

        <div class="market-info">
          <h2>Рынок игроков</h2>
          <p>
            Покупайте и продавайте зелья, созданные другими алхимиками.
            Найдите редкие экземпляры для своей коллекции.
          </p>
          <span class="market-action">Перейти на рынок</span>
        </div>
      </router-link>

    </section>
  </main>
</template>

<script setup>
import '../assets/Marketplace.css'
</script>