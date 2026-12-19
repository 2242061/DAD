<?php
namespace Database\Seeders;

use App\Models\User;
use App\Models\Wallet;
use App\Models\Tournament;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

/** Executar manualmente para criar dados fictícios idempotentes. */
class DeliveryDemoSeeder extends Seeder
{
    public function run(): void
    {
        $password = env('DEMO_PASSWORD');
        if (! is_string($password) || strlen($password) < 8) {
            throw new \RuntimeException('Definir DEMO_PASSWORD no Secret antes de executar a seed.');
        }
        for ($n = 1; $n <= 12; $n++) {
            $email = sprintf('jogador%02d@example.test', $n);
            $user = User::firstOrCreate(['email' => $email], [
                'name' => sprintf('Jogador de Demonstração %02d', $n),
                'email_verified_at' => now(),
                'password' => Hash::make($password),
            ]);
            Wallet::firstOrCreate(['user_id' => $user->id]);
        }
        $creator = User::where('email', 'jogador01@example.test')->firstOrFail();
        Tournament::firstOrCreate(['name' => 'Torneio de Demonstração - Grupo 20'], [
            'creator_id' => $creator->id, 'status' => 'registration', 'capacity' => 4,
            'min_rank' => 1, 'max_rank' => 10, 'round_minutes' => 10,
            'game_minutes' => 5, 'entry_fee' => 100,
            'commission_percent' => 10,
        ]);
        $this->command?->info('Criados/verificados 12 jogadores e um torneio fictício. NÃO representa partidas disputadas.');
    }
}
