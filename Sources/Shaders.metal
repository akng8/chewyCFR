#include <metal_stdlib>
using namespace metal;

// Poker hand representation
struct HandState {
    uint player_range_index;
    uint opponent_range_index;
    float pot_size;
    uint current_street;
};

// CFR data structures (Structure of Arrays layout for GPU efficiency)
struct CFRBuffers {
    device float* regrets;
    device float* strategies;
    device float* cumulative_strategies;
    uint num_info_sets;
    uint num_actions;
};

// Action types
constant uint ACTION_FOLD = 0;
constant uint ACTION_CALL = 1;
constant uint ACTION_RAISE = 2;

// Compute regret matching strategy from regrets
kernel void compute_strategy(
    device const float* regrets [[buffer(0)]],
    device float* strategies [[buffer(1)]],
    constant uint& num_actions [[buffer(2)]],
    uint info_set_id [[thread_position_in_grid]]
) {
    uint base_idx = info_set_id * num_actions;
    
    // Calculate sum of positive regrets
    float regret_sum = 0.0;
    for (uint a = 0; a < num_actions; a++) {
        float regret = regrets[base_idx + a];
        regret_sum += max(regret, 0.0f);
    }
    
    // Compute strategy using regret matching
    if (regret_sum > 0.0) {
        for (uint a = 0; a < num_actions; a++) {
            float regret = regrets[base_idx + a];
            strategies[base_idx + a] = max(regret, 0.0f) / regret_sum;
        }
    } else {
        // Uniform strategy if no positive regrets
        float uniform_prob = 1.0 / float(num_actions);
        for (uint a = 0; a < num_actions; a++) {
            strategies[base_idx + a] = uniform_prob;
        }
    }
}

// Update regrets based on counterfactual values (Discounted CFR)
kernel void update_regrets(
    device float* regrets [[buffer(0)]],
    device const float* counterfactual_values [[buffer(1)]],
    device const float* current_strategy [[buffer(2)]],
    constant float& reach_probability [[buffer(3)]],
    constant uint& num_actions [[buffer(4)]],
    constant float& discount [[buffer(5)]],
    uint info_set_id [[thread_position_in_grid]]
) {
    uint base_idx = info_set_id * num_actions;

    // Calculate expected value under current strategy
    float expected_value = 0.0;
    for (uint a = 0; a < num_actions; a++) {
        expected_value += current_strategy[base_idx + a] *
                         counterfactual_values[base_idx + a];
    }

    // Update regrets with discounting (Discounted CFR formula)
    for (uint a = 0; a < num_actions; a++) {
        float action_value = counterfactual_values[base_idx + a];
        float regret = action_value - expected_value;

        // Discounted CFR: regret[t+1] = (regret[t] * discount) + new_regret
        regrets[base_idx + a] = (regrets[base_idx + a] * discount) +
                                (reach_probability * regret);
    }
}

// Accumulate strategy for average strategy computation
kernel void accumulate_strategy(
    device const float* current_strategy [[buffer(0)]],
    device float* cumulative_strategy [[buffer(1)]],
    constant float& reach_probability [[buffer(2)]],
    constant uint& num_actions [[buffer(3)]],
    uint info_set_id [[thread_position_in_grid]]
) {
    uint base_idx = info_set_id * num_actions;
    
    for (uint a = 0; a < num_actions; a++) {
        cumulative_strategy[base_idx + a] += 
            reach_probability * current_strategy[base_idx + a];
    }
}

// Compute average strategy from cumulative strategy
kernel void compute_average_strategy(
    device const float* cumulative_strategy [[buffer(0)]],
    device float* average_strategy [[buffer(1)]],
    constant uint& num_actions [[buffer(2)]],
    uint info_set_id [[thread_position_in_grid]]
) {
    uint base_idx = info_set_id * num_actions;
    
    // Calculate sum of cumulative strategy
    float strategy_sum = 0.0;
    for (uint a = 0; a < num_actions; a++) {
        strategy_sum += cumulative_strategy[base_idx + a];
    }
    
    // Normalize to get average strategy
    if (strategy_sum > 0.0) {
        for (uint a = 0; a < num_actions; a++) {
            average_strategy[base_idx + a] = 
                cumulative_strategy[base_idx + a] / strategy_sum;
        }
    } else {
        // Uniform strategy if no data
        float uniform_prob = 1.0 / float(num_actions);
        for (uint a = 0; a < num_actions; a++) {
            average_strategy[base_idx + a] = uniform_prob;
        }
    }
}

// Parallel hand evaluation kernel
kernel void evaluate_hands(
    device const uint* hand_indices [[buffer(0)]],
    device const uint* board_cards [[buffer(1)]],
    device float* hand_strengths [[buffer(2)]],
    constant uint& num_board_cards [[buffer(3)]],
    uint hand_id [[thread_position_in_grid]]
) {
    // Simplified hand evaluation - you'd implement full equity calculation here
    uint hand_idx = hand_indices[hand_id * 2];
    
    // Placeholder: actual implementation would compute hand strength
    // against opponent range considering board cards
    hand_strengths[hand_id] = float(hand_idx) / 1326.0; // Normalized placeholder
}
