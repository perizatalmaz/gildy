import { createWebHistory, createRouter } from "vue-router";
import { currentUser } from '../stores/auth';

// Массив маршрутов: адрес, имя маршрута, переход на страницу, доп. инфа
const routes = [
    {
        path: "/",
        name: "home",
        component: () => import('../views/HomeView.vue'),
        meta: { title: "Главная", public: true }
    },
    {
        path: "/profile",
        name: "profile",
        component: () => import('../views/Profile.vue'),
        meta: { title: "Коллекция" }
    },
    {
        path: '/alchemy',
        name: 'alchemy',
        component: () => import('../views/Alchemy.vue'),
        meta: { title: "Алхимический стол" }
    },
    {
        path: "/guild",
        name: "guild",
        component: () => import('../views/Guild.vue'),
        meta: { title: "Гильдия" }
    },
    {
        path: "/marketplace",
        name: "marketplace",
        component: () => import('../views/Marketplace.vue'),
        meta: { title: "Рынок" }
    },
    {
        path: "/shop",
        name: "shop",
        component: () => import('../views/Shop.vue'),
        meta: { title: "Магазин зелий" }
    },
    {
        path: "/player-market",
        name: "player-market",
        component: () => import('../views/PlayerMarket.vue'),
        meta: { title: "Рынок игроков" }
    },
    {
        path: "/login",
        name: "login",
        component: () => import('../views/LoginView.vue'),
        meta: { title: "Вход", public: true }
    }
];

// Маршрутизатор - сохраняет историю браузера и получает маршруты из массива
export const router = createRouter({
    history: createWebHistory(),
    routes
});

// Перед переходом получает маршрут куда-откуда и разрешает переход
// Если страница неназвана в массиве, указывается название по умолчанию
router.beforeEach((to, from, next) => {
    document.title = to.meta.title || 'Алхимия';

    // Если страница публичная - можно перейти
    if (to.meta.public) {
        next()
        return
    }

    // Если не авторизован - возвращается на логин
    if (!currentUser.value) {
        next({ name: 'login', query: { redirect: to.fullPath } })
        return
    }

    next();
});