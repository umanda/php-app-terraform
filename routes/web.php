<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return response('hello world from Laravel', 200)
        ->header('Content-Type', 'text/plain');
});
