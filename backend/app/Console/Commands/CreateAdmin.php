<?php

namespace App\Console\Commands;

use App\Models\Admin;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

use function Laravel\Prompts\password;
use function Laravel\Prompts\text;

/**
 * Make the admin account, or change its password.
 * Run: php artisan englisom:admin
 */
#[Signature('englisom:admin')]
#[Description('Create the admin account or change its password')]
class CreateAdmin extends Command
{
    public function handle(): int
    {
        $email = text('Admin email', required: true, validate: ['email' => 'email']);
        $name = text('Name', default: 'Admin', required: true);
        $password = password('Password (at least 10 characters)', required: true, validate: ['password' => 'min:10']);

        Admin::updateOrCreate(['email' => $email], ['name' => $name, 'password' => $password]);

        $this->info("Admin {$email} is ready. Log in at ".url('/admin'));

        return self::SUCCESS;
    }
}
