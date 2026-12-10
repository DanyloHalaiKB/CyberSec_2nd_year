<?php
/**
 * Налаштування застосунку «Інформаційно-довідникова підсистема аеропорту».
 * Облікові записи MySQL створює скрипт sql/05_users_privileges.sql.
 * Якщо зміниш паролі там - зміни їх і тут.
 */
return [
    'db' => [
        'host'    => 'localhost',
        'port'    => 3306,
        'name'    => 'airport_db',
        // лише читання публічних даних (табло, довідка) - сторінки без входу
        'guest'   => ['user' => 'airport_guest', 'pass' => 'Guest#Airport2026'],
        // робочий обліковий запис персоналу (без DROP/ALTER, без DELETE журналу)
        'app'     => ['user' => 'airport_app',   'pass' => 'App#Airport2026'],
    ],
    'app' => [
        'title'            => 'Аеропорт · довідкова система',
        'airport_code'     => 'LWO',
        'timezone'         => 'Europe/Kyiv',
        'session_idle_min' => 30,   // автоматичний вихід після 30 хв бездіяльності
        'login_max_fails'  => 5,    // після 5 невдалих спроб за 15 хв вхід блокується
        'page_size'        => 25,
    ],
];
