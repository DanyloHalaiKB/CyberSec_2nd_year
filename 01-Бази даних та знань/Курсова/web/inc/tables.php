<?php
/**
 * Опис довідників для універсального модуля CrudTable (метадані).
 * type: text | int | decimal | date | time | enum | fk | bool | password
 * fk: 'sql' повертає пари id/label для випадаючого списку.
 * pattern/max/hint - правила перевірки на боці сервера (дублюють CHECK у БД,
 * щоб користувач бачив зрозумілу підказку до звернення до бази).
 */
$SIZE = ['B' => 'B', 'C' => 'C', 'D' => 'D', 'E' => 'E', 'F' => 'F'];

return [
    'airline' => [
        'title' => 'Авіакомпанії', 'pk' => 'airline_id', 'sort' => 'iata_code',
        'search' => ['iata_code', 'name', 'country'],
        'fields' => [
            'iata_code' => ['label' => 'Код IATA', 'type' => 'text', 'required' => true, 'upper' => true,
                            'pattern' => '[A-Z0-9]{2}', 'hint' => '2 латинські літери або цифри, напр. PS'],
            'name'      => ['label' => 'Назва', 'type' => 'text', 'required' => true, 'max' => 100],
            'country'   => ['label' => 'Країна', 'type' => 'text', 'required' => true, 'max' => 60],
            'phone'     => ['label' => 'Телефон', 'type' => 'text', 'max' => 20, 'pattern' => '\+?[0-9 ()-]{6,20}',
                            'hint' => 'Цифри, можна +, пробіли, дужки'],
            'website'   => ['label' => 'Сайт', 'type' => 'text', 'max' => 120, 'pattern' => 'https?://\S+',
                            'hint' => 'Адреса має починатися з http:// або https://'],
        ],
    ],
    'aircraft_model' => [
        'title' => 'Моделі ПС', 'pk' => 'model_id', 'sort' => 'manufacturer',
        'search' => ['manufacturer', 'model_name'],
        'fields' => [
            'manufacturer'  => ['label' => 'Виробник', 'type' => 'text', 'required' => true, 'max' => 60],
            'model_name'    => ['label' => 'Модель', 'type' => 'text', 'required' => true, 'max' => 60],
            'seat_capacity' => ['label' => 'Місць', 'type' => 'int', 'required' => true,
                                'pattern' => '[1-9][0-9]{0,2}', 'hint' => 'Ціле число 1-900'],
            'size_category' => ['label' => 'Категорія ICAO', 'type' => 'enum', 'required' => true, 'options' => $SIZE],
        ],
    ],
    'aircraft' => [
        'title' => 'Повітряні судна', 'pk' => 'aircraft_id', 'sort' => 'reg_number',
        'search' => ['reg_number'],
        'fields' => [
            'reg_number' => ['label' => 'Реєстрація', 'type' => 'text', 'required' => true, 'upper' => true,
                             'pattern' => '[A-Z0-9]{1,2}-[A-Z0-9]{3,5}', 'hint' => 'Формат UR-PSA'],
            'model_id'   => ['label' => 'Модель', 'type' => 'fk', 'required' => true,
                             'sql' => "SELECT model_id id, CONCAT(manufacturer, ' ', model_name) label FROM aircraft_model ORDER BY label"],
            'airline_id' => ['label' => 'Авіакомпанія', 'type' => 'fk', 'required' => true,
                             'sql' => 'SELECT airline_id id, name label FROM airline ORDER BY name'],
            'built_year' => ['label' => 'Рік випуску', 'type' => 'int', 'pattern' => '(19[6-9][0-9]|20[0-2][0-9]|2030)',
                             'hint' => 'Рік 1960-2030'],
        ],
    ],
    'airport' => [
        'title' => 'Аеропорти сполучення', 'pk' => 'airport_id', 'sort' => 'city',
        'search' => ['iata_code', 'name', 'city', 'country'],
        'fields' => [
            'iata_code' => ['label' => 'Код IATA', 'type' => 'text', 'required' => true, 'upper' => true,
                            'pattern' => '[A-Z]{3}', 'hint' => '3 латинські літери, напр. WAW'],
            'name'      => ['label' => 'Назва', 'type' => 'text', 'required' => true, 'max' => 100],
            'city'      => ['label' => 'Місто', 'type' => 'text', 'required' => true, 'max' => 60],
            'country'   => ['label' => 'Країна', 'type' => 'text', 'required' => true, 'max' => 60],
        ],
    ],
    'terminal' => [
        'title' => 'Термінали', 'pk' => 'terminal_id', 'sort' => 'terminal_code',
        'search' => ['terminal_code', 'terminal_name'],
        'fields' => [
            'terminal_code' => ['label' => 'Код', 'type' => 'text', 'required' => true, 'upper' => true, 'max' => 3],
            'terminal_name' => ['label' => 'Назва', 'type' => 'text', 'required' => true, 'max' => 80],
            'description'   => ['label' => 'Опис', 'type' => 'text', 'max' => 255],
        ],
    ],
    'gate' => [
        'title' => 'Гейти', 'pk' => 'gate_id', 'sort' => 'gate_code',
        'search' => ['gate_code'],
        'fields' => [
            'gate_code'   => ['label' => 'Гейт', 'type' => 'text', 'required' => true, 'upper' => true,
                              'pattern' => '[A-Z][0-9]{1,3}', 'hint' => 'Літера терміналу + номер, напр. A3'],
            'terminal_id' => ['label' => 'Термінал', 'type' => 'fk', 'required' => true,
                              'sql' => 'SELECT terminal_id id, terminal_name label FROM terminal ORDER BY terminal_code'],
            'max_size'    => ['label' => 'Макс. категорія ПС', 'type' => 'enum', 'required' => true, 'options' => $SIZE],
            'is_active'   => ['label' => 'Працює', 'type' => 'bool'],
        ],
    ],
    'flight' => [
        'title' => 'Рейси (розклад)', 'pk' => 'flight_id', 'sort' => 'sched_time',
        'search' => ['flight_number'],
        'fields' => [
            'flight_number' => ['label' => 'Номер рейсу', 'type' => 'text', 'required' => true, 'upper' => true,
                                'pattern' => '[A-Z0-9]{2}[0-9]{1,4}[A-Z]?', 'hint' => 'Код авіакомпанії + номер, напр. PS701'],
            'airline_id'    => ['label' => 'Авіакомпанія', 'type' => 'fk', 'required' => true,
                                'sql' => 'SELECT airline_id id, name label FROM airline ORDER BY name'],
            'direction'     => ['label' => 'Напрям', 'type' => 'enum', 'required' => true,
                                'options' => ['DEP' => 'Виліт', 'ARR' => 'Приліт']],
            'airport_id'    => ['label' => 'Аеропорт', 'type' => 'fk', 'required' => true,
                                'sql' => "SELECT airport_id id, CONCAT(city, ' (', iata_code, ')') label FROM airport ORDER BY city"],
            'sched_time'    => ['label' => 'Час', 'type' => 'time', 'required' => true],
            'duration_min'  => ['label' => 'Тривалість, хв', 'type' => 'int', 'required' => true,
                                'pattern' => '[2-9][0-9]|[1-9][0-9]{2}|1[01][0-9]{2}|1200', 'hint' => '20-1200 хв'],
            'valid_from'    => ['label' => 'Діє з', 'type' => 'date', 'required' => true],
            'valid_to'      => ['label' => 'Діє до', 'type' => 'date', 'required' => true],
        ],
    ],
    'passenger' => [
        'title' => 'Пасажири', 'pk' => 'passenger_id', 'sort' => 'last_name',
        'search' => ['last_name', 'first_name', 'passport_no', 'email'],
        'fields' => [
            'last_name'   => ['label' => 'Прізвище', 'type' => 'text', 'required' => true, 'upper' => true, 'max' => 50],
            'first_name'  => ['label' => 'Імʼя', 'type' => 'text', 'required' => true, 'upper' => true, 'max' => 50],
            'passport_no' => ['label' => 'Паспорт', 'type' => 'text', 'required' => true, 'upper' => true,
                              'pattern' => '[A-Z0-9]{6,12}', 'hint' => '6-12 латинських літер або цифр'],
            'birth_date'  => ['label' => 'Дата народження', 'type' => 'date', 'required' => true],
            'phone'       => ['label' => 'Телефон', 'type' => 'text', 'max' => 20, 'pattern' => '\+?[0-9]{7,15}',
                              'hint' => 'Лише цифри, можна + на початку'],
            'email'       => ['label' => 'E-mail', 'type' => 'text', 'max' => 100,
                              'pattern' => '[^@\s]+@[^@\s]+\.[^@\s]+', 'hint' => 'Адреса e-mail'],
        ],
    ],
    'ticket' => [
        'title' => 'Квитки', 'pk' => 'ticket_id', 'sort' => 'ticket_id',
        'search' => ['ticket_number', 'seat'],
        'fields' => [
            'ticket_number' => ['label' => '№ квитка', 'type' => 'text', 'required' => true,
                                'pattern' => '[0-9]{13}', 'hint' => '13 цифр'],
            'passenger_id'  => ['label' => 'Пасажир', 'type' => 'fk', 'required' => true,
                                'sql' => "SELECT passenger_id id, CONCAT(last_name, ' ', first_name, ' · ', passport_no) label
                                            FROM passenger ORDER BY last_name, first_name"],
            'instance_id'   => ['label' => 'Рейс / дата', 'type' => 'fk', 'required' => true,
                                'sql' => "SELECT fi.instance_id id, CONCAT(f.flight_number, ' · ', fi.flight_date) label
                                            FROM flight_instance fi JOIN flight f ON f.flight_id = fi.flight_id
                                           ORDER BY fi.flight_date, f.sched_time"],
            'travel_class'  => ['label' => 'Клас', 'type' => 'enum', 'required' => true,
                                'options' => ['ECONOMY' => 'Економ', 'BUSINESS' => 'Бізнес']],
            'seat'          => ['label' => 'Місце', 'type' => 'text', 'upper' => true,
                                'pattern' => '[0-9]{1,2}[A-K]', 'hint' => 'Ряд + літера, напр. 12C'],
            'price'         => ['label' => 'Ціна, EUR', 'type' => 'decimal', 'required' => true],
            'baggage_kg'    => ['label' => 'Багаж, кг', 'type' => 'int', 'pattern' => '[0-9]|[1-5][0-9]|6[0-4]',
                                'hint' => '0-64 кг'],
            'checked_in'    => ['label' => 'Зареєстрований', 'type' => 'bool'],
        ],
    ],
    'app_user' => [
        'title' => 'Користувачі системи', 'pk' => 'user_id', 'sort' => 'login',
        'search' => ['login', 'full_name'],
        'fields' => [
            'login'         => ['label' => 'Логін', 'type' => 'text', 'required' => true,
                                'pattern' => '[a-z0-9_.]{3,30}', 'hint' => '3-30 символів: a-z, 0-9, _ .'],
            'password_hash' => ['label' => 'Пароль', 'type' => 'password'],
            'full_name'     => ['label' => 'ПІБ', 'type' => 'text', 'required' => true, 'max' => 100],
            'role'          => ['label' => 'Роль', 'type' => 'enum', 'required' => true,
                                'options' => ['dispatcher' => 'Диспетчер', 'admin' => 'Адміністратор']],
            'is_active'     => ['label' => 'Активний', 'type' => 'bool'],
        ],
    ],
];
