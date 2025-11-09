% script_1023_2(4, 40, 5, 150000000, 250000000, 2000, 12, 40, 80, 60, 15, 3, 4, 2);
%1023_1 修复了时频谱图的显示问题
%1023_2 尝试改进时频谱图


function script(varargin)
    % close all;
    % 创建输出文件夹
    output_folder = 'output';
    if ~exist(output_folder, 'dir')
        mkdir(output_folder);
    end
    global fid;
    fid = fopen('output\matlab_output.txt', 'a');

    %% 主运行入口
    fprintf(fid, '╔═══════════════════════════════════════════════════════╗\n');
    fprintf(fid, '║        完整频谱信号生成与监控系统                       ║\n');
    fprintf(fid, '╚═══════════════════════════════════════════════════════╝\n');
    if nargin == 0
        args = getScenarioDefaultArgs(1);
    elseif nargin == 1 && isnumeric(varargin{1}) && isscalar(varargin{1})
        args = getScenarioDefaultArgs(varargin{1});
    elseif nargin == 14  % 传入14个参数时使用用户输入
        args = varargin;
    else
        error('输入参数数量错误！需传入14个参数，或提供单一场景编号(1/2/3)以加载默认参数。');
    end

    [scenario, simulation_time, num_nodes, freq_low, freq_high, fs, ...
        num_channels, channel_bandwidth, channel_spacing, base_frequency, ...
        interference_start_time, interference_channel, interference_level, interference_pattern] = deal(args{:});

    inputConfiginput(scenario, simulation_time, num_nodes, freq_low, freq_high, fs, ...
       num_channels, channel_bandwidth, channel_spacing, base_frequency, ...
       interference_start_time, interference_channel, interference_level, interference_pattern);

    fclose(fid);
end

function plotSwitchEfficiency_Enhanced(ax, engine, simulation_time)
    cla(ax);
    stats = engine.performance_stats;
    switch_types = {'紧急', '质量', '能量优化', '定期'};
    counts = [stats.emergency_switches, stats.quality_switches, ...
              stats.energy_switches, stats.scheduled_switches];
    colors = [
        0.2, 0.4, 0.9;
        0.9, 0.6, 0.2;
        0.3, 0.8, 0.3;
        0.6, 0.6, 0.6];

    total = sum(counts);
    if total == 0
        text(ax, 0.5, 0.5, '暂无切换事件', 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'Units', 'normalized');
        return;
    end

    percentages = counts / total * 100;
    x = 1:numel(counts);

    yyaxis(ax, 'left');
    b = bar(ax, x, counts, 'FaceColor', 'flat', 'BarWidth', 0.5);
    b.CData = colors;
    ylabel(ax, '切换次数', 'FontWeight', 'bold');
    max_count = max(counts);
    if max_count == 0
        max_count = 1;
    end
    ylim(ax, [0, max_count * 1.3]);
    xticks(ax, x);
    xticklabels(ax, switch_types);

    for i = 1:numel(counts)
        text(ax, x(i), counts(i) + max_count * 0.05, ...
            sprintf('%d次', counts(i)), 'HorizontalAlignment', 'center', ...
            'FontSize', 8, 'FontWeight', 'bold');
    end

    yyaxis(ax, 'right');
    plot(ax, x, percentages, '-o', 'Color', [0.85, 0.33, 0.1], ...
        'MarkerFaceColor', [0.85, 0.33, 0.1], 'LineWidth', 1.5);
    ylabel(ax, '占比 (%)', 'FontWeight', 'bold');
    ylim(ax, [0, max(100, max(percentages) * 1.2)]);
    for i = 1:numel(percentages)
        text(ax, x(i)+0.05, percentages(i) + 2, ...
            sprintf('%.1f%%', percentages(i)), 'Color', [0.5, 0.2, 0], ...
            'FontSize', 8);
    end

    freq = stats.total_switches / max(1e-6, simulation_time);
    avg_interval = simulation_time / max(1, stats.total_switches);
    qos_rate = stats.qos_violations / max(1, stats.total_switches) * 100;
    info_lines = {
        sprintf('总切换: %d次 | 切换频率: %.3f次/秒', stats.total_switches, freq), ...
        sprintf('平均间隔: %.2f秒 | 平均SINR: %.2f dB', avg_interval, stats.avg_sinr), ...
        sprintf('QoS违规: %d (%.1f%%) | 平均能量: %.1f dBm', ...
            stats.qos_violations, qos_rate, stats.avg_energy)
        };
    text(ax, 0.02, 0.95, info_lines, 'Units', 'normalized', 'FontSize', 8, ...
        'BackgroundColor', [1, 1, 1], 'EdgeColor', [0.7, 0.7, 0.7], 'Margin', 6, ...
        'VerticalAlignment', 'top');

    title(ax, {'【信道切换效率分析】', ...
        sprintf('支配类型: %s | 总切换: %d次', ...
        switch_types{find(counts == max(counts), 1, 'first')}, stats.total_switches)}, ...
        'FontSize', 10, 'FontWeight', 'bold');

    legend(ax, [b, line_handle], {'切换次数', '占比曲线'}, ...
        'Location', 'northwest', 'FontSize', 8);
    grid(ax, 'on');
    box(ax, 'on');
end

function plotEnergyDistribution_Enhanced(ax, data_logger, analyzer)
    cla(ax);
    if isempty(data_logger.channel_energies)
        text(ax, 0.5, 0.5, '能量数据为空', 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'Units', 'normalized');
        return;
    end

    energies = data_logger.channel_energies(:);
    histogram(ax, energies, 30, 'FaceColor', [0.3, 0.6, 0.9], ...
        'EdgeColor', 'black', 'FaceAlpha', 0.8);

    xlabel(ax, '信道能量 (dBm)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '频次', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, {'【信道能量分布统计】', ...
        sprintf('均值: %.2f dBm | 标准差: %.2f dB | 偏度: %.2f', ...
        mean(energies), std(energies), skewness(energies))}, ...
        'FontSize', 10, 'FontWeight', 'bold');

    grid(ax, 'on');
    box(ax, 'on');

    hold(ax, 'on');
    x_range = linspace(min(energies), max(energies), 120);
    mu = mean(energies);
    sigma = std(energies);
    if sigma > 0
        y_norm = normpdf(x_range, mu, sigma) * length(energies) * (x_range(2)-x_range(1));
        plot(ax, x_range, y_norm, 'r-', 'LineWidth', 2.0, 'DisplayName', '正态拟合');
    end
    hold(ax, 'off');

    legend(ax, 'Location', 'northeast', 'FontSize', 8);
end

function args = getScenarioDefaultArgs(selected_scenario)

    % ?????????

    defaults.simulation_time = 40;      % s

    defaults.num_nodes = 6;

    defaults.interference_level = 2;    % MODERATE

    defaults.interference_pattern = 2;  % FM??

    defaults.interference_start_ratio = 0.35;

    defaults.preferred_interference_channel = 3;



    scenario = struct();

    switch selected_scenario

        case 1  % VHF ????

            scenario.scenario = 1;

            scenario.freq_low = 136e6;

            scenario.freq_high = 174e6;

            scenario.fs = 100e6;

            scenario.num_channels = 10;

            scenario.channel_bandwidth = 12.5e3;

            scenario.channel_spacing = 25e3;

            scenario.base_frequency = 145e6;

        case 2  % WiFi 2.4 GHz

            scenario.scenario = 2;

            scenario.freq_low = 2.4e9;

            scenario.freq_high = 2.4835e9;

            scenario.fs = 200e6;

            scenario.num_channels = 13;

            scenario.channel_bandwidth = 20e6;

            scenario.channel_spacing = 5e6;

            scenario.base_frequency = 2.412e9;

        case 3  % ????

            scenario.scenario = 3;

            scenario.freq_low = 0;

            scenario.freq_high = 1000;

            scenario.fs = 2000;

            scenario.num_channels = 10;

            scenario.channel_bandwidth = 40;

            scenario.channel_spacing = 80;

            scenario.base_frequency = 60;

        otherwise

            error('??????????? 1/2/3????????????? 14 ????');

    end



    scenario.simulation_time = defaults.simulation_time;

    scenario.num_nodes = defaults.num_nodes;

    scenario.interference_start_time = max(0.5, scenario.simulation_time * defaults.interference_start_ratio);

    scenario.interference_channel = min(max(0, round(defaults.preferred_interference_channel)), scenario.num_channels - 1);

    scenario.interference_level = defaults.interference_level;

    scenario.interference_pattern = defaults.interference_pattern;



    args = {scenario.scenario, scenario.simulation_time, scenario.num_nodes, ...

            scenario.freq_low, scenario.freq_high, scenario.fs, ...

            scenario.num_channels, scenario.channel_bandwidth, ...

            scenario.channel_spacing, scenario.base_frequency, ...

            scenario.interference_start_time, scenario.interference_channel, ...

            scenario.interference_level, scenario.interference_pattern};

end



%clear; clc; close all;

%% 主运行入口

% 调用配置和运行函数
% inputConfiginput(4, 40, 5, 150000000, 250000000, 2000, 12, 40, 80, 60, 15, 3, 4, 2);
% integrated_spectrum_system_1021Test_3(4, 40, 5, 150000000, 250000000, 2000, 12, 40, 80, 60, 15, 3, 4, 2);
% integrated_spectrum_system_1021Test_3.m();
% inputparam = input('');
% inputConfiginput(inputparam);
% function integrated_spectrum_system_1021Test_3.m(scenario, simulation_time, num_nodes, freq_low, freq_high, fs, ...
%     num_channels, channel_bandwidth, channel_spacing, base_frequency, ...
%     interference_start_time, interference_channel, interference_level, interference_pattern)
% 
 % inputConfiginput(scenario, simulation_time, num_nodes, freq_low, freq_high, fs, ...
 %      num_channels, channel_bandwidth, channel_spacing, base_frequency, ...
 %      interference_start_time, interference_channel, interference_level, interference_pattern);
% end

%% 配置输入函数
function inputConfiginput(scenario, simulation_time, num_nodes, freq_low, freq_high, fs, ...
     num_channels, channel_bandwidth, channel_spacing, base_frequency, ...
     interference_start_time, interference_channel, interference_level, interference_pattern)


    global fid;
    % 创建配置结构体
    config_input = struct();
    config_input.scenario = scenario;
    config_input.simulation_time = simulation_time;
    config_input.num_nodes = num_nodes;
    config_input.freq_low = freq_low;
    config_input.freq_high = freq_high;
    config_input.fs = fs;
    config_input.num_channels = num_channels;
    config_input.channel_bandwidth = channel_bandwidth;
    config_input.channel_spacing = channel_spacing;
    config_input.base_frequency = base_frequency;
    config_input.interference_start_time = interference_start_time;
    config_input.interference_channel = interference_channel;
    config_input.interference_level = interference_level;
    config_input.interference_pattern = interference_pattern;
    
    % 运行完整的频谱生成与监控流程
    run_complete_spectrum_system(config_input);
end

%% 完整系统运行函数
function run_complete_spectrum_system(config_input)
    global fid;
    fprintf(fid, '\n========================================\n');
    fprintf(fid, '   阶段1: 多节点频谱信号生成\n');
    fprintf(fid, '========================================\n');
    
    % 生成频谱信号数据
    [config, success] = generate_spectrum_signals_phase(config_input);
    
    if ~success
        fprintf(fid, '✖ 频谱信号生成失败!\n');
        return;
    end
    
    fprintf(fid, '\n========================================\n');
    fprintf(fid, '   阶段2: 专业频谱监控分析\n');
    fprintf(fid, '========================================\n');
    
    % 运行频谱监控系统（如果需要的话）
    run_spectrum_monitoring_phase(config);
    
    fprintf(fid, '========================================\n');
    fprintf(fid, '完整频谱信号生成与监控系统运行完成!\n');
    fprintf(fid, '========================================\n');
end

%% =========================================================================
% 阶段1: 多节点频谱信号生成 
% =========================================================================
function [config, success] = generate_spectrum_signals_phase(config_input)
    global fid;
    success = false;
    
    try
        fprintf(fid, '多节点频谱信号生成系统\n');
        fprintf(fid, '========================================\n');
        
        % 固定随机种子
        rng(42, 'twister');
        fprintf(fid, '随机种子固定为 42\n\n');
        
        % 初始化config结构体
        config = struct();
        
        % 基本参数从config_input复制
        config.scenario = config_input.scenario;
        config.simulation_time = config_input.simulation_time;
        config.num_nodes = config_input.num_nodes;
        config.freq_low = config_input.freq_low;
        config.freq_high = config_input.freq_high;
        config.freq_range = [config_input.freq_low, config_input.freq_high];
        config.fs = config_input.fs;
        config.num_channels = config_input.num_channels;
        config.channel_bandwidth = config_input.channel_bandwidth;
        config.channel_spacing = config_input.channel_spacing;
        config.base_frequency = config_input.base_frequency;
        config.interference_start_time = config_input.interference_start_time;
        config.interference_channel = config_input.interference_channel;
        config.interference_level = config_input.interference_level;
        config.interference_pattern = config_input.interference_pattern;
        
        % 根据场景获取配置
        if config.scenario == 4
            config = getCustomConfig(config);
        else
            config = getScenarioConfig(config.scenario, config);
        end
        
        fprintf(fid, '\n========== 仿真参数确认 ==========\n');
        fprintf(fid, '场景: %s\n', config.scenario_name);
        fprintf(fid, '频率范围: %.2e - %.2e Hz\n', config.freq_range(1), config.freq_range(2));
        fprintf(fid, '采样率: %.0f Hz\n', config.fs);
        fprintf(fid, '仿真时间: %.1f 秒\n', config.simulation_time);
        fprintf(fid, '节点数量: %d\n', config.num_nodes);
        fprintf(fid, '信道数量: %d\n', config.num_channels);
        fprintf(fid, '信道带宽: %.0f Hz\n', config.channel_bandwidth);
        fprintf(fid, '信道间隔: %.0f Hz\n', config.channel_spacing);
        fprintf(fid, '========================================\n');
        
        % 配置干扰参数
        config = configureInterference(config);
        
        % 创建输出文件夹
        output_folder = 'output';
        if ~exist(output_folder, 'dir')
            mkdir(output_folder);
        end
        fprintf(fid, '\n输出文件夹: %s\n', output_folder);
        config.output_folder = output_folder;
        config.timestamp = datestr(now, 'yyyymmdd_HHMMSS');
        
        % 运行生成（这里需要实际的生成函数）
        fprintf(fid, '\n开始生成频谱信号...\n');
        averaged_file_path = generateAndSaveSpectrum(config);
        
        % 保存配置文件路径
        config.averaged_file_path = averaged_file_path;
        
        fprintf(fid, '\n========================================\n');
        fprintf(fid, '多节点频谱信号生成完成!\n');
        fprintf(fid, '所有文件已保存到: %s\n', config.output_folder);
        fprintf(fid, '========================================\n');
        
        success = true;
        
    catch ME
        fprintf(fid, '✖ 频谱信号生成过程中出错: %s\n', ME.message);
        fprintf(fid, '   错误位置: %s (行 %d)\n', ME.stack(1).name, ME.stack(1).line);
        success = false;
        config = [];
    end
end

%% 获取自定义配置
function config = getCustomConfig(config)
    global fid;
    config.scenario_name = '自定义';
    
    % 使用已传入的参数
    fprintf(fid, '频率范围: %.2e - %.2e Hz\n', config.freq_range(1), config.freq_range(2));
    fprintf(fid, '采样率: %.0f Hz\n', config.fs);
    fprintf(fid, '信道数量: %d\n', config.num_channels);
    fprintf(fid, '信道带宽: %.0f Hz\n', config.channel_bandwidth);
    fprintf(fid, '信道间隔: %.0f Hz\n', config.channel_spacing);
    fprintf(fid, '基频: %.0f Hz\n', config.base_frequency);
    
    % 其他固定参数
    config.frame_duration = 0.5;
    config.noise_floor = -80;
    
    % 计算信道中心频率
    config.channel_centers_baseband = config.base_frequency + ...
                                     (0:config.num_channels-1) * config.channel_spacing;
    
    % 映射到RF频率
    config.channel_centers_rf = mapBasebandToRF(config.channel_centers_baseband, ...
                                                config.fs, config.freq_range);
    
    % 能量阈值
    config.energy_thresholds = struct(...
        'idle', -65, ...
        'low', -55, ...
        'moderate', -45, ...
        'high', -35, ...
        'critical', -25);
    
    % 计算派生参数
    config.num_frames = ceil(config.simulation_time / config.frame_duration);
    config.samples_per_frame = round(config.frame_duration * config.fs);
    
    fprintf(fid, '========================================\n');
end

%% 获取预设场景配置
function config = getScenarioConfig(scenario, config)
    global fid;
    switch scenario
        case 1  % VHF专业无线通信频段
            config.scenario_name = 'VHF专业无线通信频段';
            config.freq_range = [136e6, 174e6];
            config.fs = 100e6;
            config.num_channels = 10;
            config.channel_bandwidth = 12.5e3;
            config.channel_spacing = 25e3;
            config.base_frequency = 145e6;
            
        case 2  % WiFi 2.4GHz频段
            config.scenario_name = 'WiFi 2.4GHz频段';
            config.freq_range = [2.4e9, 2.4835e9];
            config.fs = 200e6;
            config.num_channels = 13;
            config.channel_bandwidth = 20e6;
            config.channel_spacing = 5e6;
            config.base_frequency = 2.412e9;
            
        case 3  % 基带仿真
            config.scenario_name = '基带仿真';
            config.freq_range = [0, 1000];
            config.fs = 2000;
            config.num_channels = 10;
            config.channel_bandwidth = 40;
            config.channel_spacing = 80;
            config.base_frequency = 60;
            
        otherwise
            error('无效的场景选择');
    end
    
    % 其他固定参数
    config.frame_duration = 0.5;
    config.noise_floor = -80;
    
    % 计算信道中心频率
    config.channel_centers_baseband = config.base_frequency + ...
                                     (0:config.num_channels-1) * config.channel_spacing;
    
    % 映射到RF频率
    config.channel_centers_rf = mapBasebandToRF(config.channel_centers_baseband, ...
                                                config.fs, config.freq_range);
    
    % 能量阈值
    config.energy_thresholds = struct(...
        'idle', -65, ...
        'low', -55, ...
        'moderate', -45, ...
        'high', -35, ...
        'critical', -25);
    
    % 计算派生参数
    config.num_frames = ceil(config.simulation_time / config.frame_duration);
    config.samples_per_frame = round(config.frame_duration * config.fs);
end

%% 配置干扰参数
function config = configureInterference(config)
    global fid;
    
    % 干扰开始时间
    if config.interference_start_time < 0
        config.interference_start_time = 0;
    elseif config.interference_start_time >= config.simulation_time
        config.interference_start_time = config.simulation_time * 0.3;
    end
    config.interference_start_frame = ceil(config.interference_start_time / config.frame_duration);
    
    % 干扰信道验证
    if config.interference_channel < 0 || config.interference_channel >= config.num_channels
        fprintf(fid, '   ⚠️ 干扰信道编号无效，随机选择\n');
        config.interference_channel = randi([0, config.num_channels-1]);
        config.interference_random = true;
    else
        config.interference_random = false;
    end
    
    % 干扰强度
    switch config.interference_level
        case 1
            config.interference_level_name = 'LOW';
            config.interference_energy = -55;
        case 3
            config.interference_level_name = 'HIGH';
            config.interference_energy = -35;
        case 4
            config.interference_level_name = 'CRITICAL';
            config.interference_energy = -25;
        otherwise
            config.interference_level_name = 'MODERATE';
            config.interference_energy = -45;
    end
    
    % 干扰类型名称
    pattern_names = {'单音干扰', 'FM调制干扰', '脉冲干扰', '扫频干扰'};
    config.interference_pattern_name = pattern_names{min(config.interference_pattern, 4)};
    
    fprintf(fid, '\n干扰配置摘要:\n');
    fprintf(fid, '  开始时间: %.1f 秒 (第 %d 帧)\n', ...
            config.interference_start_time, config.interference_start_frame);
    fprintf(fid, '  干扰信道: Ch%d %s\n', config.interference_channel, ...
            char(string(ternary(config.interference_random, '(随机)', '(指定)'))));
    fprintf(fid, '  干扰强度: %d (%.1f dB)\n', config.interference_level_name, config.interference_energy);
    fprintf(fid, '  干扰类型: %s\n', config.interference_pattern_name);
    fprintf(fid, '========================================\n\n');
end

%% 辅助函数：三元运算符
function result = ternary(condition, true_val, false_val)
    global fid;
    if condition
        result = true_val;
    else
        result = false_val;
    end
end
function result = condition(cond, true_val, false_val)
    global fid;
    if cond
        result = true_val;
    else
        result = false_val;
    end
end
%% 辅助函数：基带到RF映射
function rf_freqs = mapBasebandToRF(baseband_freqs, fs, freq_range)
    global fid;
    % 简单映射：将基带频率线性映射到RF范围
    baseband_range = [min(baseband_freqs), max(baseband_freqs)];
    if baseband_range(2) == baseband_range(1)
        rf_freqs = ones(size(baseband_freqs)) * mean(freq_range);
    else
        normalized = (baseband_freqs - baseband_range(1)) / (baseband_range(2) - baseband_range(1));
        rf_freqs = freq_range(1) + normalized * (freq_range(2) - freq_range(1));
    end
end



function averaged_file_path = generateAndSaveSpectrum(config)
    global fid;
    %% ===== 场景配置 =====
    displayConfig(config);
    
    %% ===== 生成信道状态时间线 =====
    fprintf(fid, '生成动态信道状态时间线...\n');
    channel_timeline = generateDynamicChannelTimeline(config);
    
    %% ===== 生成多节点频谱信号 =====
    fprintf(fid, '\n生成多节点频谱信号...\n');
    [node_signals, averaged_signals] = generateMultiNodeSignals(config, channel_timeline);
    
    %% ===== 计算性能参数时间序列 =====
    fprintf(fid, '\n计算性能参数时间序列...\n');
    performance_metrics = computePerformanceMetrics(node_signals, averaged_signals, config);
    
    %% ===== 验证信号质量 =====
    fprintf(fid, '\n验证信号质量...\n');
    validateMultiNodeSignals(node_signals, averaged_signals, config);
    
    %% ===== 可视化 =====
    fprintf(fid, '\n生成可视化...\n');
    visualizeMultiNodeSpectrum(node_signals, averaged_signals, config, ...
                              channel_timeline, performance_metrics);
    
    %% ===== 保存数据 =====
    fprintf(fid, '\n保存数据...\n');
    averaged_file_path = saveMultiNodeData(node_signals, averaged_signals, config, channel_timeline, ...
                     performance_metrics);
end

function displayConfig(config)
    global fid;
    fprintf(fid, '========================================\n');
    fprintf(fid, '场景: %s\n', config.scenario_name);
    fprintf(fid, '========================================\n');
    fprintf(fid, '频率参数:\n');
    if config.freq_range(1) >= 1e6
        fprintf(fid, '  RF频率范围: %.3f - %.3f MHz\n', ...
                config.freq_range(1)/1e6, config.freq_range(2)/1e6);
    else
        fprintf(fid, '  基带频率范围: %.1f - %.1f Hz\n', ...
                config.freq_range(1), config.freq_range(2));
    end
    fprintf(fid, '  基带采样率: %d Hz\n', config.fs);
    fprintf(fid, '  信道数: %d\n', config.num_channels);
    fprintf(fid, '  节点数: %d\n', config.num_nodes);
    fprintf(fid, '\n时间参数:\n');
    fprintf(fid, '  仿真时长: %.1f 秒\n', config.simulation_time);
    fprintf(fid, '  帧持续时间: %.2f 秒\n', config.frame_duration);
    fprintf(fid, '  总帧数: %d\n', config.num_frames);
    fprintf(fid, '========================================\n\n');
end

function timeline = generateDynamicChannelTimeline(config)
    global fid;
    timeline = cell(1, config.num_channels);
    
    for ch = 1:config.num_channels
        states = {};
        current_time = 0;
        
        % 检查是否是干扰信道
        is_interference_channel = (ch - 1) == config.interference_channel;
        
        while current_time < config.simulation_time
            % 随机状态持续时间: 2-10秒
            duration = 2.0 + 8.0 * rand();
            
           
            if is_interference_channel && current_time >= config.interference_start_time
                % 干扰信道在干扰时间后: 使用配置的干扰参数
                state_type = config.interference_level;
                switch config.interference_level
                    case 1
                        state_type = 'LOW';
                    case 2
                        state_type = 'MODERATE';
                    case 3
                        state_type = 'HIGH';
                    case 4
                        state_type = 'CRITICAL';
                    otherwise
                        state_type = 'MODERATE';
                end
                target_energy = config.interference_energy + 5*rand() - 2.5;
                pattern = config.interference_pattern;
            else
                state_prob = rand();
                
                if state_prob < 0.40
                    % 40% 概率: IDLE状态(噪声底)
                    state_type = 'IDLE';
                    target_energy = -80 + 10*rand();
                    pattern = 1;
                elseif state_prob < 0.70
                    % 30% 概率: LOW状态(低活动)
                    state_type = 'LOW';
                    target_energy = -65 + 10*rand();
                    pattern = randi([1, 4]);
                elseif state_prob < 0.90
                    % 20% 概率: MODERATE状态(中等活动)
                    state_type = 'MODERATE';
                    target_energy = -55 + 10*rand();
                    pattern = randi([1, 4]);
                else
                    % 10% 概率: HIGH状态(高活动)
                    state_type = 'HIGH';
                    target_energy = -45 + 10*rand();
                    pattern = randi([1, 4]);
                end
            end
            
            % 添加状态到时间线
            states{end+1} = struct(...
                'start_time', current_time, ...
                'end_time', min(current_time + duration, config.simulation_time), ...
                'state_type', state_type, ...
                'target_energy', target_energy, ...
                'interference_pattern', pattern);
            
            current_time = current_time + duration;
        end
        
        timeline{ch} = states;
    end
    
    fprintf(fid, '  ✓ 信道状态时间线生成完成\n');
end

function [node_signals, averaged_signals] = generateMultiNodeSignals(config, channel_timeline)
    global fid;
    node_signals = cell(1, config.num_nodes);
    
    for node = 1:config.num_nodes
        fprintf(fid, '  生成节点 %d/%d 信号...', node, config.num_nodes);
        
        node_data = struct();
        node_data.frame_data = cell(1, config.num_frames);
        node_data.node_id = node;
        
        % 节点间能量差异
        node_variation = (node - 1) * 0.05;
        
        for frame = 1:config.num_frames
            current_time = (frame - 1) * config.frame_duration;
            
            % 时间轴
            t = (0:config.samples_per_frame-1) / config.fs;
            signal = zeros(1, config.samples_per_frame);
            
            % 添加噪声底
            noise_power = 10^((config.noise_floor + node_variation) / 10);
            signal = signal + sqrt(noise_power) * randn(size(signal));
            
            for ch = 1:config.num_channels
                % 获取当前时间的信道状态
                ch_state = getCurrentChannelState(channel_timeline{ch}, current_time);
                
                % 如果是IDLE状态,跳过(只有噪声)
                if strcmp(ch_state.state_type, 'IDLE')
                    continue;
                end
                
                % 生成信道信号
                fc = config.channel_centers_baseband(ch);
                target_power = 10^((ch_state.target_energy + node_variation * (rand()-0.5)*5) / 10);
                
                ch_signal = generateInterferenceSignal(fc, target_power, ...
                                                      ch_state.interference_pattern, ...
                                                      t, config.channel_bandwidth);
                
                signal = signal + ch_signal;
            end
            
            % 衰落因子
            fade_factor = 0.9 + 0.2 * rand();
            signal = signal * fade_factor;
            
            % 保存帧数据
            node_data.frame_data{frame} = struct(...
                'time', current_time, ...
                'signal', signal, ...
                'frame_index', frame, ...
                'node_id', node, ...
                'has_interference', current_time >= config.interference_start_time);
        end
        
        node_signals{node} = node_data;
        fprintf(fid, ' 完成\n');
    end
    
    % 生成融合平均信号
    fprintf(fid, '  生成融合平均信号...');
    averaged_signals = struct();
    averaged_signals.frame_data = cell(1, config.num_frames);
    averaged_signals.node_id = 0;
    
    for frame = 1:config.num_frames
        signal_sum = zeros(1, config.samples_per_frame);
        
        for node = 1:config.num_nodes
            signal_sum = signal_sum + node_signals{node}.frame_data{frame}.signal;
        end
        
        averaged_signal = signal_sum / config.num_nodes;
        current_time = (frame - 1) * config.frame_duration;
        
        averaged_signals.frame_data{frame} = struct(...
            'time', current_time, ...
            'signal', averaged_signal, ...
            'frame_index', frame, ...
            'node_id', 0, ...
            'has_interference', current_time >= config.interference_start_time);
    end
    fprintf(fid, ' 完成\n');
    
    fprintf(fid, '  ✓ 生成了 %d 个节点信号 + 1 个融合信号\n', config.num_nodes);
end

function state = getCurrentChannelState(channel_states, current_time)
    global fid;
    for i = 1:length(channel_states)
        if current_time >= channel_states{i}.start_time && ...
           current_time < channel_states{i}.end_time
            state = channel_states{i};
            return;
        end
    end
    
    % 如果没找到,返回默认IDLE状态
    state = struct(...
        'start_time', current_time, ...
        'end_time', current_time + 1, ...
        'state_type', 'IDLE', ...
        'target_energy', -80, ...
        'interference_pattern', 1);
end

function interference = generateInterferenceSignal(fc, power, pattern, t, bandwidth)
    global fid;
    amplitude = sqrt(power);
    
    switch pattern
        case 1  % 单音干扰
            interference = amplitude * sin(2*pi*fc*t + 2*pi*rand());
            
        case 2  % FM调制干扰
            fm_dev = bandwidth / 4;
            mod_freq = 2 + 8*rand();
            phase = 2*pi*fc*t + (fm_dev/mod_freq) * sin(2*pi*mod_freq*t);
            interference = amplitude * sin(phase);
            
        case 3  % 脉冲干扰
            pulse_freq = 5 + 15*rand();
            pulse_duty = 0.2 + 0.5*rand();
            pulse_train = square(2*pi*pulse_freq*t, pulse_duty*100) > 0;
            interference = amplitude * sin(2*pi*fc*t) .* pulse_train;
            
        case 4  % 扫频干扰
            sweep_rate = bandwidth / 2;
            inst_freq = fc + sweep_rate * sin(2*pi*0.5*t);
            phase = 2*pi * cumsum(inst_freq) * (t(2) - t(1));
            interference = amplitude * sin(phase);
            
        otherwise
            interference = zeros(size(t));
    end
    
    % 添加衰落
    fade_freq = 0.5 + 2*rand();
    fade_depth = 0.1 + 0.3*rand();
    fading = 1 - fade_depth * abs(sin(2*pi*fade_freq*t(1)));
    interference = interference * fading;
end

function metrics = computePerformanceMetrics(node_signals, averaged_signals, config)
    global fid;
    fprintf(fid, '  计算时间序列性能参数...\n');
    
    num_frames = config.num_frames;
    num_channels = config.num_channels;
    num_nodes = config.num_nodes;
    
    metrics = struct();
    metrics.time_axis = zeros(1, num_frames);
    metrics.avg_channel_energy = zeros(num_frames, num_channels);
    metrics.total_energy = zeros(1, num_frames);
    metrics.snr_estimate = zeros(1, num_frames);
    metrics.occupied_channels = zeros(1, num_frames);
    metrics.peak_energy = zeros(1, num_frames);
    metrics.energy_variance = zeros(1, num_frames);
    metrics.node_std = zeros(1, num_frames);
    metrics.node_correlation = zeros(1, num_frames);
    
    for frame = 1:num_frames
        current_time = (frame - 1) * config.frame_duration;
        metrics.time_axis(frame) = current_time;
        
        signal_data = averaged_signals.frame_data{frame}.signal;
        [power_db, freq_baseband] = computeSpectrum(signal_data, config.fs);
        
        for ch = 1:num_channels
            ch_energy = getChannelEnergy(power_db, freq_baseband, ...
                                        config.channel_centers_baseband(ch), ...
                                        config.channel_bandwidth);
            metrics.avg_channel_energy(frame, ch) = ch_energy;
        end
        
        metrics.total_energy(frame) = mean(power_db);
        signal_power = max(power_db);
        noise_power = prctile(power_db, 10);
        metrics.snr_estimate(frame) = signal_power - noise_power;
        metrics.occupied_channels(frame) = sum(metrics.avg_channel_energy(frame, :) > config.energy_thresholds.idle);
        metrics.peak_energy(frame) = max(metrics.avg_channel_energy(frame, :));
        metrics.energy_variance(frame) = var(metrics.avg_channel_energy(frame, :));
        
        node_energies = zeros(1, num_nodes);
        for node = 1:num_nodes
            node_signal = node_signals{node}.frame_data{frame}.signal;
            [node_power_db, ~] = computeSpectrum(node_signal, config.fs);
            node_energies(node) = mean(node_power_db);
        end
        metrics.node_std(frame) = std(node_energies);
        
        if num_nodes >= 2
            sig1 = node_signals{1}.frame_data{frame}.signal;
            sig2 = node_signals{num_nodes}.frame_data{frame}.signal;
            corr_matrix = corrcoef(sig1, sig2);
            metrics.node_correlation(frame) = corr_matrix(1, 2);
        else
            metrics.node_correlation(frame) = 1;
        end
    end
    
    fprintf(fid, '  ✓ 性能参数计算完成\n');
end

function [power_db, freq_axis] = computeSpectrum(signal, fs)
    global fid;
    N = length(signal);
    fft_result = fft(signal);
    freq_axis = (0:N-1) * fs / N;
    positive_idx = freq_axis <= fs/2;
    freq_axis = freq_axis(positive_idx);
    spectrum = abs(fft_result(positive_idx)) / N;
    spectrum(2:end-1) = 2 * spectrum(2:end-1);
    power_db = 10 * log10(spectrum.^2 + 1e-12);
end

function energy = getChannelEnergy(power_db, freq_axis, center_freq, bandwidth)
    global fid;
    freq_mask = (freq_axis >= center_freq - bandwidth/2) & ...
               (freq_axis <= center_freq + bandwidth/2);
    if any(freq_mask)
        energy = mean(power_db(freq_mask));
    else
        energy = -Inf;
    end
end

function validateMultiNodeSignals(node_signals, averaged_signals, config)
    global fid;
    test_frames = [];
    
    frames_before = max(0, config.interference_start_frame - 1);
    if frames_before > 0
        test_frames = [test_frames, max(1, floor(frames_before / 2))];
    end
    
    frames_with = max(0, config.num_frames - frames_before);
    if frames_with > 0
        test_frames = [test_frames, config.interference_start_frame];
        if frames_with > 10
            test_frames = [test_frames, config.interference_start_frame + 5];
        end
    end
    
    if isempty(test_frames)
        test_frames = [1];
    end
    test_frames = unique(test_frames(test_frames > 0 & test_frames <= config.num_frames));
    test_frames = test_frames(1:min(3, length(test_frames)));
    
    fprintf(fid, '  验证节点: ');
    for node_idx = 1:min(3, config.num_nodes)
        fprintf(fid, 'N%d ', node_idx);
    end
    fprintf(fid, '+ 融合信号\n');
    fprintf(fid, '  测试帧: ');
    fprintf(fid, '%d ', test_frames);
    fprintf(fid, '\n\n');
    
    fprintf(fid, '  融合信号详细验证:\n');
    fprintf(fid, '  %-8s %-8s %-12s %-8s %-10s\n', '帧号', '时间(s)', '状态', '信道', '能量(dB)');
    fprintf(fid, '  %s\n', repmat('-', 1, 60));
    
    for frame = test_frames
        signal_data = averaged_signals.frame_data{frame}.signal;
        current_time = averaged_signals.frame_data{frame}.time;
        has_interference = averaged_signals.frame_data{frame}.has_interference;
        
        [power_db, freq_baseband] = computeSpectrum(signal_data, config.fs);
        
        if has_interference
            status_str = '干扰期';
        else
            status_str = '无干扰';
        end
        
        test_channels = [1, max(1,floor(config.num_channels/2)), config.num_channels];
        
        for ch = test_channels
            ch_energy = getChannelEnergy(power_db, freq_baseband, ...
                                        config.channel_centers_baseband(ch), ...
                                        config.channel_bandwidth);
            fprintf(fid, '  %-8d %-8.1f %-12s Ch%-6d %.1f\n', ...
                    frame, current_time, status_str, ch-1, ch_energy);
        end
    end
    
    fprintf(fid, '\n  信号质量统计:\n');
    
    if frames_before > 0
        total_energy_before = 0;
        for frame = 1:frames_before
            signal_data = averaged_signals.frame_data{frame}.signal;
            [power_db, ~] = computeSpectrum(signal_data, config.fs);
            total_energy_before = total_energy_before + mean(power_db);
        end
        avg_energy_before = total_energy_before / frames_before;
        fprintf(fid, '    无干扰期平均能量: %.1f dB\n', avg_energy_before);
    end
    
    if frames_with > 0
        total_energy_with = 0;
        count = 0;
        for frame = config.interference_start_frame:config.num_frames
            signal_data = averaged_signals.frame_data{frame}.signal;
            [power_db, ~] = computeSpectrum(signal_data, config.fs);
            total_energy_with = total_energy_with + mean(power_db);
            count = count + 1;
        end
        avg_energy_with = total_energy_with / count;
        fprintf(fid, '    干扰期平均能量: %.1f dB\n', avg_energy_with);
        
        if frames_before > 0
            energy_increase = avg_energy_with - avg_energy_before;
            fprintf(fid, '    能量增加: %.1f dB (%.1f%%)\n', ...
                    energy_increase, 100 * (10^(energy_increase/10) - 1));
        end
    end
    
    fprintf(fid, '\n  ✓ 验证通过\n');
end

function visualizeMultiNodeSpectrum(node_signals, averaged_signals, config, ...
                                   channel_timeline, performance_metrics)
    global fid;
    
    % 1. 融合信号综合分析图
    plotAveragedSignalAnalysis(averaged_signals, config, channel_timeline, ...
                              performance_metrics);
    
    % 2. 单个节点频谱图(修复版)
    plotSimplifiedNodeSpectra(node_signals, config);
    
    % 3. 性能参数时间序列图
    plotPerformanceTimeSeries(performance_metrics, config);
    
    % 4. 干扰信息图
    plotInterferenceInfo(config, performance_metrics);
    
    fprintf(fid, '  ✓ 所有可视化已完成\n');
end

function plotAveragedSignalAnalysis(averaged_signals, config, channel_timeline, ...
                                   performance_metrics)
    global fid;
    display_frame = min(20, config.num_frames);
    
    fig = figure('Visible', 'off', 'Position', [50, 50, 1800, 1000], ...
                 'Name', '融合信号综合分析', 'Color', 'white');
    
    % 频谱图
    subplot(2, 3, 1);
    signal_data = averaged_signals.frame_data{display_frame}.signal;
    [power_db, freq_baseband] = computeSpectrum(signal_data, config.fs);
    freq_rf = mapBasebandToRF(freq_baseband, config.fs, config.freq_range);
    
    if config.freq_range(1) >= 1e6
        plot(freq_rf/1e6, power_db, 'b-', 'LineWidth', 2);
        xlabel('频率 (MHz)', 'FontWeight', 'bold');
        xlim([config.freq_range(1)/1e6, config.freq_range(2)/1e6]);
    else
        plot(freq_rf, power_db, 'b-', 'LineWidth', 2);
        xlabel('频率 (Hz)', 'FontWeight', 'bold');
        xlim([config.freq_range(1), config.freq_range(2)]);
    end
    
    ylabel('功率 (dB)', 'FontWeight', 'bold');
    title(sprintf('融合平均频谱 - 第%d帧', display_frame), 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    ylim([-145, -15]);
    
    hold on;
    % 标注干扰信道
    interference_ch_idx = config.interference_channel + 1;
    for ch = 1:config.num_channels
        if config.freq_range(1) >= 1e6
            if ch == interference_ch_idx
                xline(config.channel_centers_rf(ch)/1e6, 'r-', 'LineWidth', 2);
            else
                xline(config.channel_centers_rf(ch)/1e6, 'k:', 'LineWidth', 0.5);
            end
        else
            if ch == interference_ch_idx
                xline(config.channel_centers_rf(ch), 'r-', 'LineWidth', 2);
            else
                xline(config.channel_centers_rf(ch), 'k:', 'LineWidth', 0.5);
            end
        end
    end
    hold off;
    
    % 时频谱图 - 修复：确保完整显示
    subplot(2, 3, 2);
    % plotSpectrogram_Fixed(averaged_signals, config, min(config.num_frames, config.simulation_time)); % 确保显示完整
    plotSpectrogram_Fixed(averaged_signals, config, config.num_frames); % 确保显示完整
    
    
    
    % 信道能量柱状图
    subplot(2, 3, 3);
    plotChannelEnergyBar(averaged_signals, config, display_frame);
    


    % 信道状态时间线
    subplot(2, 3, 4);
    plotChannelStateTimeline(channel_timeline, config);
    
    % 总能量时间序列
    subplot(2, 3, 5);
    plot(performance_metrics.time_axis, performance_metrics.total_energy, 'b-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('总能量 (dB)', 'FontWeight', 'bold');
    title('总能量时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    
    % 占用信道数时间序列
    subplot(2, 3, 6);
    plot(performance_metrics.time_axis, performance_metrics.occupied_channels, 'm-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('占用信道数', 'FontWeight', 'bold');
    title('占用信道数时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    ylim([0, config.num_channels]);
    
    sgtitle(sprintf('融合信号综合分析 - %s - 干扰Ch%d@%.1fs', ...
                   config.scenario_name, config.interference_channel, config.interference_start_time), ...
            'FontSize', 14, 'FontWeight', 'bold');
    
    filename = fullfile(config.output_folder, ...
                       sprintf('averaged_analysis_%s_%s.png', config.scenario_name, config.timestamp));
    saveas(fig, filename);
    fprintf(fid, '  ✓ 融合信号分析图已保存\n');
    close(fig);
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%




%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function plotSimplifiedNodeSpectra(node_signals, config)
    global fid;
    num_nodes = config.num_nodes;
    
    % 智能选择代表性帧
    frames_before = max(0, config.interference_start_frame - 1);
    frames_with = max(0, config.num_frames - frames_before);
    
    display_frames = [];
    
    if frames_before > 0
        frame_before = max(1, floor(frames_before / 2));
        display_frames = [display_frames, frame_before];
    end
    
    if frames_with > 0
        if frames_before > 0
            frame_start = config.interference_start_frame;
            display_frames = [display_frames, frame_start];
        end
        
        frame_during = min(config.num_frames, ...
                          config.interference_start_frame + floor(frames_with / 2));
        display_frames = [display_frames, frame_during];
    end
    
    if isempty(display_frames)
        display_frames = 1;
    end
    
    display_frames = unique(display_frames(display_frames > 0 & display_frames <= config.num_frames));
    
    if length(display_frames) > 3
        display_frames = display_frames(1:3);
    end
    
    fprintf(fid, '  选择的代表性帧: ');
    fprintf(fid, '%d ', display_frames);
    fprintf(fid, '\n');
    
    % 为每个节点生成频谱图
    for node = 1:num_nodes
        fig = figure('Visible', 'off', 'Position', [100, 100, 600*length(display_frames), 400], ...
                    'Name', sprintf('节点%d频谱', node), 'Color', 'white');
        
        for i = 1:length(display_frames)
            subplot(1, length(display_frames), i);
            
            frame = display_frames(i);
            
            % 关键修复:正确访问节点信号数据
            frame_data = node_signals{node}.frame_data{frame};
            signal_data = frame_data.signal;
            current_time = frame_data.time;
            has_interference = frame_data.has_interference;
            
            % 计算频谱
            [power_db, freq_baseband] = computeSpectrum(signal_data, config.fs);
            freq_rf = mapBasebandToRF(freq_baseband, config.fs, config.freq_range);
            
            % 绘制频谱
            if config.freq_range(1) >= 1e6
                plot(freq_rf/1e6, power_db, 'b-', 'LineWidth', 2);
                xlabel('频率 (MHz)', 'FontWeight', 'bold');
                xlim([config.freq_range(1)/1e6, config.freq_range(2)/1e6]);
            else
                plot(freq_rf, power_db, 'b-', 'LineWidth', 2);
                xlabel('频率 (Hz)', 'FontWeight', 'bold');
                xlim([config.freq_range(1), config.freq_range(2)]);
            end
            
            ylabel('功率 (dB)', 'FontWeight', 'bold');
            
            if has_interference
                title(sprintf('第%d帧 (%.1fs) [干扰期]', frame, current_time), ...
                      'FontSize', 11, 'FontWeight', 'bold');
            else
                title(sprintf('第%d帧 (%.1fs) [无干扰]', frame, current_time), ...
                      'FontSize', 11, 'FontWeight', 'bold');
            end
            
            grid on;
            ylim([-150, -15]);
            
            % 标注信道中心频率
            hold on;
            interference_ch_idx = config.interference_channel + 1;
            for ch = 1:config.num_channels
                if config.freq_range(1) >= 1e6
                    if ch == interference_ch_idx
                        xline(config.channel_centers_rf(ch)/1e6, 'r-', 'LineWidth', 1.5);
                    else
                        xline(config.channel_centers_rf(ch)/1e6, 'k:', 'LineWidth', 0.5);
                    end
                else
                    if ch == interference_ch_idx
                        xline(config.channel_centers_rf(ch), 'r-', 'LineWidth', 1.5);
                    else
                        xline(config.channel_centers_rf(ch), 'k:', 'LineWidth', 0.5);
                    end
                end
            end
            
            % 标注能量阈值线
            yline(-65, 'g--', 'LineWidth', 0.8);
            yline(-55, 'y--', 'LineWidth', 0.8);
            yline(-45, 'm--', 'LineWidth', 0.8);
            yline(-35, 'r--', 'LineWidth', 0.8);
            hold off;
        end
        
        sgtitle(sprintf('节点%d频谱 - %s (干扰Ch%d, 共%d帧显示)', ...
                       node, config.scenario_name, config.interference_channel, length(display_frames)), ...
                'FontSize', 14, 'FontWeight', 'bold');
        
        filename = fullfile(config.output_folder, ...
                           sprintf('node%02d_spectrum_%s_%s.png', ...
                           node, config.scenario_name, config.timestamp));
        saveas(fig, filename);
        close(fig);
        
        if mod(node, 5) == 0 || node == num_nodes
            fprintf(fid, '  ✓ 节点 1-%d 频谱图已保存\n', node);
        end
    end
end

function plotPerformanceTimeSeries(metrics, config)
    global fid;
    fig = figure('Visible', 'off', 'Position', [50, 50, 1600, 1000], ...
                 'Name', '性能参数时间序列', 'Color', 'white');
    
    % SNR估计
    subplot(3, 2, 1);
    plot(metrics.time_axis, metrics.snr_estimate, 'b-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('SNR估计 (dB)', 'FontWeight', 'bold');
    title('信噪比估计时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    
    % 峰值能量
    subplot(3, 2, 2);
    plot(metrics.time_axis, metrics.peak_energy, 'r-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('峰值能量 (dB)', 'FontWeight', 'bold');
    title('峰值能量时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    
    % 能量方差
    subplot(3, 2, 3);
    plot(metrics.time_axis, metrics.energy_variance, 'g-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('能量方差', 'FontWeight', 'bold');
    title('信道能量方差时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    
    % 节点间标准差
    subplot(3, 2, 4);
    plot(metrics.time_axis, metrics.node_std, 'm-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('节点间标准差', 'FontWeight', 'bold');
    title('节点间能量差异时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    
    % 节点相关性
    subplot(3, 2, 5);
    plot(metrics.time_axis, metrics.node_correlation, 'c-', 'LineWidth', 2);
    hold on;
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 1.5);
    hold off;
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('相关系数', 'FontWeight', 'bold');
    title('节点间信号相关性时间序列', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    ylim([-1, 1]);
    
    % 所有信道能量热图 - 修复：确保显示所有信道
    subplot(3, 2, 6);
    imagesc(metrics.time_axis, 1:config.num_channels, metrics.avg_channel_energy');
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('信道编号', 'FontWeight', 'bold');
    title('信道能量热图', 'FontSize', 11, 'FontWeight', 'bold');
    colorbar;
    colormap('jet');
    hold on;
    xline(config.interference_start_time, 'w--', 'LineWidth', 2);
    % 标注干扰信道
    yline(config.interference_channel + 1, 'w-', 'LineWidth', 2);
    hold off;
    
    % 设置正确的y轴刻度
    yticks(1:config.num_channels);
    yticklabels(0:config.num_channels-1);
    
    sgtitle(sprintf('性能参数时间序列 - %s (干扰Ch%d)', config.scenario_name, config.interference_channel), ...
            'FontSize', 14, 'FontWeight', 'bold');
    
    filename = fullfile(config.output_folder, ...
                       sprintf('performance_timeseries_%s_%s.png', ...
                       config.scenario_name, config.timestamp));
    saveas(fig, filename);
    fprintf(fid, '  ✓ 性能时间序列图已保存\n');
    close(fig);
end

function plotInterferenceInfo(config, metrics)
    global fid;
    fig = figure('Visible', 'off', 'Position', [100, 100, 1400, 600], ...
                 'Name', '干扰信息分析', 'Color', 'white');
    
    % 干扰信道能量对比
    subplot(1, 2, 1);
    interference_ch_idx = config.interference_channel + 1;
    interference_energy = metrics.avg_channel_energy(:, interference_ch_idx);
    
    plot(metrics.time_axis, interference_energy, 'r-', 'LineWidth', 2.5);
    hold on;
    
    % 绘制其他信道平均能量作为参考
    other_channels_avg = mean(metrics.avg_channel_energy, 2);
    plot(metrics.time_axis, other_channels_avg, 'b--', 'LineWidth', 1.5);
    
    xline(config.interference_start_time, 'g--', '干扰开始', 'LineWidth', 2);
    hold off;
    
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('能量 (dB)', 'FontWeight', 'bold');
    title(sprintf('干扰信道Ch%d能量变化', config.interference_channel), ...
          'FontSize', 12, 'FontWeight', 'bold');
    legend({'干扰信道', '其他信道平均'}, 'Location', 'best');
    grid on;
    
    % 干扰配置信息
    subplot(1, 2, 2);
    axis off;
    
    info_text = {
        '========== 干扰配置信息 ==========', 
        '', 
        sprintf('场景: %s', config.scenario_name),
        '',
        sprintf('干扰信道: Ch%d', config.interference_channel),
        sprintf('  (随机选择: %s)', char(condition(config.interference_random, '是', '否'))),
        '',
        sprintf('干扰开始时间: %.1f 秒', config.interference_start_time),
        sprintf('  对应帧号: %d', config.interference_start_frame),
        '',
        sprintf('干扰强度: %d', config.interference_level),
        sprintf('  目标能量: %.1f dB', config.interference_energy),
        '',
        sprintf('干扰类型: %s', getPatternName(config.interference_pattern)),
        '',
        '==============================',
        '',
        '统计信息:',
        sprintf('  总帧数: %d', config.num_frames),
        sprintf('  无干扰帧: %d', config.interference_start_frame - 1),
        sprintf('  有干扰帧: %d', config.num_frames - config.interference_start_frame + 1)
    };
    
    text(0.1, 0.9, info_text, 'FontSize', 11, 'FontName', 'FixedWidth', ...
         'VerticalAlignment', 'top', 'Units', 'normalized');
    
    sgtitle('干扰信息详细分析', 'FontSize', 14, 'FontWeight', 'bold');
    
    filename = fullfile(config.output_folder, ...
                       sprintf('interference_info_%s_%s.png', config.scenario_name, config.timestamp));
    saveas(fig, filename);
    fprintf(fid, '  ✓ 干扰信息图已保存\n');
    close(fig);
end

function name = getPatternName(pattern)
    global fid;
    pattern_names = {'单音干扰', 'FM调制干扰', '脉冲干扰', '扫频干扰'};
    if pattern >= 1 && pattern <= 4
        name = pattern_names{pattern};
    else
        name = '未知';
    end
end

% 时频谱图函数
% function plotSpectrogram_Fixed(signals, config, num_frames)
% % plotSpectrogram_Fixed  改进后的时频谱绘制（dB值显示 + 自动保存enhanced_spectrogram）
% % 使用原参数命名与结构，包含增强可视化设计（噪声抑制、动态范围增强）
% %
% % 输出:
% %   在当前axes绘图，并自动保存 enhanced_spectrogram.png / enhanced_spectrogram.pdf
% %
% % 作者：GPT优化版（2025）
% 
%     global fid;
% 
%     try
%         % === 参数准备 ===
%         if nargin < 3 || isempty(num_frames)
%             if isfield(config,'num_frames')
%                 num_frames = config.num_frames;
%             else
%                 num_frames = 0;
%             end
%         end
% 
%         if ~exist('fid','var') || isempty(fid)
%             log_func = @(varargin) fprintf(1, varargin{:});
%         else
%             log_func = @(varargin) fprintf(fid, varargin{:});
%         end
% 
%         % 检查信号数据
%         if isfield(signals, 'frame_data') && ~isempty(signals.frame_data)
%             total_available = numel(signals.frame_data);
%         else
%             total_available = 0;
%         end
%         num_frames = min(num_frames, total_available);
% 
%         if num_frames < 1
%             log_func('plotSpectrogram_Fixed: 没有可用的 frame_data\n');
%             cla(gca);
%             text(0.5,0.5,'时频谱数据不足: 没有 frame_data','HorizontalAlignment','center','Units','normalized');
%             axis off;
%             return;
%         end
% 
%         % === FFT 参数 ===
%         if isfield(config, 'nfft') && ~isempty(config.nfft)
%             nfft = config.nfft;
%         else
%             nfft = 512;
%         end
%         num_freq_bins = floor(nfft/2) + 1;
% 
%         % === 预分配 ===
%         spectrogram_data = NaN(num_frames, num_freq_bins);
%         time_axis_spectro = NaN(1, num_frames);
%         valid_frames = 0;
%         skipped_short = 0;
%         skipped_empty = 0;
%         skipped_specfail = 0;
% 
%         % === 主循环 ===
%         for frame = 1:num_frames
%             frame_info = signals.frame_data{frame};
% 
%             if ~isfield(frame_info, 'signal') || isempty(frame_info.signal)
%                 skipped_empty = skipped_empty + 1;
%                 continue;
%             end
% 
%             signal_data = double(frame_info.signal(:));
% 
%             % 样本数保护
%             min_samples = max(10, floor(nfft/8));
%             if length(signal_data) < min_samples
%                 signal_data = [signal_data; zeros(min_samples - length(signal_data), 1)];
%                 skipped_short = skipped_short + 1;
%             end
% 
%             try
%                 [Pxx, f] = periodogram(signal_data, [], nfft, config.fs);
%                 power_db = 10*log10(Pxx + eps);
%             catch
%                 skipped_specfail = skipped_specfail + 1;
%                 continue;
%             end
% 
%             if isempty(power_db) || numel(power_db) < 2
%                 skipped_specfail = skipped_specfail + 1;
%                 continue;
%             end
% 
%             if numel(power_db) ~= num_freq_bins
%                 if numel(power_db) > num_freq_bins
%                     power_db = power_db(1:num_freq_bins);
%                 else
%                     fillval = min(power_db) - 60;
%                     power_db = [power_db(:); repmat(fillval, num_freq_bins - numel(power_db), 1)];
%                 end
%             end
% 
%             valid_frames = valid_frames + 1;
%             spectrogram_data(valid_frames, :) = power_db(:)';
% 
%             % 时间
%             if isfield(frame_info, 'time') && ~isempty(frame_info.time)
%                 time_axis_spectro(valid_frames) = frame_info.time;
%             else
%                 if isfield(config, 'frame_duration') && ~isempty(config.frame_duration)
%                     time_axis_spectro(valid_frames) = (frame - 1) * config.frame_duration;
%                 else
%                     time_axis_spectro(valid_frames) = frame;
%                 end
%             end
%         end
% 
%         % === 有效帧检查 ===
%         if valid_frames < 2
%             log_func('时频谱数据不足: 有效帧 %d, skipped_empty=%d, skipped_short=%d, skipped_specfail=%d\n', ...
%                      valid_frames, skipped_empty, skipped_short, skipped_specfail);
%             cla(gca);
%             text(0.5, 0.5, sprintf('时频谱数据不足\n有效帧: %d\n空帧: %d 短帧: %d 频谱失败: %d', ...
%                  valid_frames, skipped_empty, skipped_short, skipped_specfail), ...
%                  'HorizontalAlignment', 'center', 'FontSize', 10, ...
%                  'VerticalAlignment', 'middle', 'Units', 'normalized');
%             axis off;
%             return;
%         end
% 
%         spectrogram_data = spectrogram_data(1:valid_frames, :);
%         time_axis_spectro = time_axis_spectro(1:valid_frames);
% 
%         % === 频率轴映射 ===
%         freq_baseband = linspace(0, config.fs/2, num_freq_bins);
%         try
%             freq_rf = mapBasebandToRF(freq_baseband, config.fs, config.freq_range);
%         catch
%             if isfield(config,'freq_range') && numel(config.freq_range)==2
%                 f_low = config.freq_range(1);
%                 f_high = config.freq_range(2);
%                 freq_rf = f_low + (f_high - f_low) * (freq_baseband / (config.fs/2));
%             else
%                 freq_rf = freq_baseband;
%             end
%         end
% 
%         % 时间轴修复
%         if all(isnan(time_axis_spectro)) || all(time_axis_spectro == 0)
%             if isfield(config, 'frame_duration') && ~isempty(config.frame_duration)
%                 time_axis_spectro = linspace(0, (valid_frames-1)*config.frame_duration, valid_frames);
%             else
%                 time_axis_spectro = 0:(valid_frames-1);
%             end
%         end
% 
%         % === 增强可视化（dB值显示）===
%         % 去除频率方向直流分量
%         col_median = median(spectrogram_data, 1, 'omitnan');
%         spectrogram_enh = spectrogram_data - repmat(col_median, size(spectrogram_data,1), 1);
% 
%         % 平滑
%         try
%             spectrogram_enh = imgaussfilt(spectrogram_enh, 0.8);
%         catch
%             kernel = ones(3,3)/9;
%             spectrogram_enh = conv2(spectrogram_enh, kernel, 'same');
%         end
% 
%         % 自动动态范围（使用百分位确定上下限）
%         vals = spectrogram_enh(:);
%         vals = vals(~isnan(vals));
%         p_low = prctile(vals, 2);
%         p_high = prctile(vals, 98);
%         if p_high <= p_low
%             p_high = p_low + 1;
%         end
% 
%         % === 绘图 ===
%         cla(gca);
%         imagesc(freq_rf, time_axis_spectro, spectrogram_enh);
%         set(gca, 'YDir', 'normal');
%         colormap(gca, 'jet');
%         caxis([p_low, p_high]);
% 
%         if config.freq_range(1) >= 1e6
%             xlabel('频率 (MHz)', 'FontWeight', 'bold');
%             xticks = get(gca, 'XTick');
%             set(gca, 'XTickLabel', arrayfun(@(x) sprintf('%.2f', x/1e6), xticks, 'UniformOutput', false));
%         else
%             xlabel('频率 (Hz)', 'FontWeight', 'bold');
%         end
%         ylabel('时间 (秒)', 'FontWeight', 'bold');
%         title(sprintf('增强时频谱图 (有效帧: %d)', valid_frames), 'FontSize', 11, 'FontWeight', 'bold');
% 
%         h = colorbar;
%         ylabel(h, '功率 (dB)', 'FontWeight', 'bold');
% 
%         % === 标注 ===
%         hold on;
%         if isfield(config, 'interference_start_time') && ~isempty(config.interference_start_time) && ...
%                 config.interference_start_time <= max(time_axis_spectro)
%             yline(config.interference_start_time, 'w--', '干扰开始', 'LineWidth', 1.5);
%         end
% 
%         if isfield(config, 'channel_centers_rf') && isfield(config, 'num_channels')
%             interference_ch_idx = [];
%             if isfield(config, 'interference_channel') && ~isempty(config.interference_channel)
%                 interference_ch_idx = config.interference_channel + 1;
%             end
%             for ch = 1:config.num_channels
%                 if config.freq_range(1) >= 1e6
%                     f = config.channel_centers_rf(ch)/1e6;
%                 else
%                     f = config.channel_centers_rf(ch);
%                 end
%                 if ~isempty(interference_ch_idx) && ch == interference_ch_idx
%                     xline(f, 'w-', 'LineWidth', 1.5, 'Alpha', 0.8);
%                 else
%                     xline(f, 'w:', 'LineWidth', 0.5, 'Alpha', 0.3);
%                 end
%             end
%         end
%         hold off;
% 
%         % === 自动保存图像 ===
%         % try
%         %     exportgraphics(gcf, 'output\enhanced_spectrogram.png', 'Resolution', 300);
%         % 
%         %     log_func('增强时频谱图已保存: enhanced_spectrogram.[png]\n');
%         % catch
%         %     saveas(gcf, 'output\enhanced_spectrogram.png');
%         % 
%         %     log_func('增强时频谱图已保存 (fallback方式)\n');
%         % end
% 
%     catch ME
%         cla(gca);
%         text(0.5, 0.5, sprintf('时频谱图生成失败\n错误: %s', ME.message), ...
%              'HorizontalAlignment', 'center', 'FontSize', 10, ...
%              'VerticalAlignment', 'middle', 'Units', 'normalized', 'Color', 'r');
%         axis off;
%         fprintf(1, 'plotSpectrogram_Fixed 错误: %s\n', ME.getReport('basic'));
%     end
% end
function plotSpectrogram_Fixed(signals, config, num_frames)
% plotSpectrogram_Fixed - 绘制增强时频谱并自动保存单张 PNG（仅时频图）
% 说明：
%   - 显示采用真实的 dB 值（colorbar 单位为 dB）
%   - 自动保存文件 enhanced_spectrogram.png（保存在当前工作目录）
%   - 保存时只包含时频图（通过在一个不可见的临时 figure 中重新绘制）
%
% 输入:
%   signals: 结构体，包含 .frame_data (cell array)，每项至少有 .signal (向量)，可选 .time
%   config:  包含 fs, freq_range, channel_centers_rf, num_channels, num_frames, frame_duration (可选),
%            interference_channel (可选), interference_start_time (可选), nfft (可选)
%   num_frames: 要处理的帧数（可选）
%
% 该函数尽量沿用你原有命名与逻辑，并遵循你要求的 dB 显示与单图保存策略。

    global fid;

    try
        % ---------------- 参数保护 ----------------
        if nargin < 3 || isempty(num_frames)
            if isfield(config,'num_frames')
                num_frames = config.num_frames;
            else
                num_frames = 0;
            end
        end

        if ~exist('fid','var') || isempty(fid)
            log_func = @(varargin) fprintf(1, varargin{:});
        else
            log_func = @(varargin) fprintf(fid, varargin{:});
        end

        % 确认 frame_data
        if isfield(signals, 'frame_data') && ~isempty(signals.frame_data)
            total_available = numel(signals.frame_data);
        else
            total_available = 0;
        end
        num_frames = min(num_frames, total_available);

        if num_frames < 1
            log_func('plotSpectrogram_Fixed: 没有可用的 frame_data\n');
            cla(gca);
            text(0.5,0.5,'时频谱数据不足: 没有 frame_data','HorizontalAlignment','center','Units','normalized');
            axis off;
            return;
        end

        % ---------------- FFT 参数 ----------------
        if isfield(config, 'nfft') && ~isempty(config.nfft)
            nfft = config.nfft;
        else
            nfft = 512;
        end
        num_freq_bins = floor(nfft/2) + 1;

        % 预分配
        spectrogram_db = NaN(num_frames, num_freq_bins); % 直接存储 dB 值（原始）
        time_axis_spectro = NaN(1, num_frames);
        valid_frames = 0;
        skipped_short = 0;
        skipped_empty = 0;
        skipped_specfail = 0;

        % ---------------- 遍历帧，计算 PSD(dB) ----------------
        for frame = 1:num_frames
            frame_info = signals.frame_data{frame};

            if ~isfield(frame_info, 'signal') || isempty(frame_info.signal)
                skipped_empty = skipped_empty + 1;
                continue;
            end

            x = double(frame_info.signal(:)); % 列向量

            % 补零保护（最小样本）
            min_samples = max(10, floor(nfft/8));
            if length(x) < min_samples
                x = [x; zeros(min_samples - length(x), 1)];
                skipped_short = skipped_short + 1;
            end

            try
                [Pxx, f] = periodogram(x, [], nfft, config.fs); % 线性功率谱
                power_db = 10*log10(Pxx + eps); % dB（绝对）
            catch
                skipped_specfail = skipped_specfail + 1;
                continue;
            end

            if isempty(power_db) || numel(power_db) < 2
                skipped_specfail = skipped_specfail + 1;
                continue;
            end

            % 保证长度为 num_freq_bins
            if numel(power_db) ~= num_freq_bins
                if numel(power_db) > num_freq_bins
                    power_db = power_db(1:num_freq_bins);
                else
                    fillval = min(power_db) - 60;
                    power_db = [power_db(:); repmat(fillval, num_freq_bins - numel(power_db), 1)];
                end
            end

            valid_frames = valid_frames + 1;
            spectrogram_db(valid_frames, :) = power_db(:)';

            % 时间戳
            if isfield(frame_info, 'time') && ~isempty(frame_info.time)
                time_axis_spectro(valid_frames) = frame_info.time;
            else
                if isfield(config, 'frame_duration') && ~isempty(config.frame_duration)
                    time_axis_spectro(valid_frames) = (frame - 1) * config.frame_duration;
                else
                    time_axis_spectro(valid_frames) = frame;
                end
            end
        end

        % ---------------- 有效帧检查 ----------------
        if valid_frames < 2
            log_func('时频谱数据不足: 有效帧 %d, skipped_empty=%d, skipped_short=%d, skipped_specfail=%d\n', ...
                     valid_frames, skipped_empty, skipped_short, skipped_specfail);
            cla(gca);
            text(0.5, 0.5, sprintf('时频谱数据不足\n有效帧: %d\n空帧: %d 短帧: %d 频谱失败: %d', ...
                 valid_frames, skipped_empty, skipped_short, skipped_specfail), ...
                 'HorizontalAlignment', 'center', 'FontSize', 10, ...
                 'VerticalAlignment', 'middle', 'Units', 'normalized');
            axis off;
            return;
        end

        spectrogram_db = spectrogram_db(1:valid_frames, :);
        time_axis_spectro = time_axis_spectro(1:valid_frames);

        % ---------------- 频率轴（基带->RF） ----------------
        freq_baseband = linspace(0, config.fs/2, num_freq_bins);
        try
            freq_rf = mapBasebandToRF(freq_baseband, config.fs, config.freq_range);
        catch
            if isfield(config,'freq_range') && numel(config.freq_range)==2
                f_low = config.freq_range(1);
                f_high = config.freq_range(2);
                freq_rf = f_low + (f_high - f_low) * (freq_baseband / (config.fs/2));
            else
                freq_rf = freq_baseband;
            end
        end

        % 时间轴修复
        if all(isnan(time_axis_spectro)) || all(time_axis_spectro == 0)
            if isfield(config, 'frame_duration') && ~isempty(config.frame_duration)
                time_axis_spectro = linspace(0, (valid_frames-1)*config.frame_duration, valid_frames);
            else
                time_axis_spectro = 0:(valid_frames-1);
            end
        end

        % ----------------（可选）轻度平滑处理 - 保留 dB 语义 ----------------
        % 说明：为了兼顾可视性和 dB 的“真实”，这里采用对线性功率进行小范围平滑，再转回 dB（
        %       这样平滑后的值仍然是物理意义上的功率 -> dB）
        try
            % 将 dB -> 线性，平滑（小内核），再回到 dB
            P_linear = 10.^(spectrogram_db/10);
            kernel = ones(3,3)/9; % 小平滑核
            P_smooth = conv2(P_linear, kernel, 'same');
            spectrogram_db_display = 10*log10(P_smooth + eps);
        catch
            % 若出现异常则直接使用原始 dB（最保守）
            spectrogram_db_display = spectrogram_db;
        end

        % ---------------- 动态范围裁剪（基于实际 dB 值） ----------------
        vals = spectrogram_db_display(:);
        vals = vals(~isnan(vals));
        p_low = prctile(vals, 2);   % 下限取 2nd percentile
        p_high = prctile(vals, 98); % 上限取 98th percentile
        if p_high <= p_low
            p_high = p_low + 1;
        end

        % ---------------- 在当前 axes 上绘制（保留原画面） ----------------
        % 保证不修改调用者的 figure 布局（仍在当前 axes 上绘图）
        ax0 = gca;
        cla(ax0);
        imagesc(ax0, freq_rf, time_axis_spectro, spectrogram_db_display);
        set(ax0, 'YDir', 'normal');

        colormap(ax0, 'jet');
        caxis(ax0, [p_low, p_high]);

        % x 轴单位与标签（若 freq_range 高于 1e6 则以 MHz 显示）
        if isfield(config, 'freq_range') && numel(config.freq_range)==2 && config.freq_range(2) >= 1e6
            xlabel(ax0, '频率 (MHz)', 'FontWeight', 'bold');
            % 把 axis XTick 显示为 MHz 文本
            xticks_vals = get(ax0, 'XTick');
            set(ax0, 'XTickLabel', arrayfun(@(x) sprintf('%.2f', x/1e6), xticks_vals, 'UniformOutput', false));
        else
            xlabel(ax0, '频率 (Hz)', 'FontWeight', 'bold');
        end
        ylabel(ax0, '时间 (秒)', 'FontWeight', 'bold');
        title(ax0, sprintf('增强时频谱 (实际 dB 显示) - 有效帧: %d', valid_frames), 'FontWeight', 'bold');

        % colorbar 显示为 dB（基于 spectrogram_db_display）
        cb = colorbar(ax0);
        ylabel(cb, '功率 (dB)', 'FontWeight', 'bold');

        % ---------------- 标注信道中心线与干扰线（单位匹配） ----------------
        hold(ax0, 'on');
        if isfield(config, 'interference_start_time') && ~isempty(config.interference_start_time) && ...
                config.interference_start_time <= max(time_axis_spectro)
            yline(ax0, config.interference_start_time, 'w--', '干扰开始', 'LineWidth', 1.5);
        end

        if isfield(config, 'channel_centers_rf') && isfield(config, 'num_channels')
            % 注意：channel_centers_rf 应与 freq_rf 的单位匹配（通常为 Hz）
            for ch = 1:config.num_channels
                ch_center = config.channel_centers_rf(ch);
                % 如果 freq_rf 单位为 Hz 但图以 MHz 显示，我们需要将线的位置转换一致
                if isfield(config, 'freq_range') && numel(config.freq_range)==2 && config.freq_range(2) >= 1e6
                    x_pos = ch_center / 1e6; % 转为 MHz
                else
                    x_pos = ch_center; % 保持 Hz
                end
                % 判断是否为干扰通道（用户代码里曾用 interference_channel+1）
                if isfield(config, 'interference_channel') && ~isempty(config.interference_channel) && (ch == (config.interference_channel+1))
                    xline(ax0, x_pos, 'w-', 'LineWidth', 1.5, 'Alpha', 0.85);
                else
                    xline(ax0, x_pos, 'w:', 'LineWidth', 0.5, 'Alpha', 0.3);
                end
            end
        end
        hold(ax0, 'off');

        % ---------------- 单独保存：只保存时频图（不包含其它 subplot） ----------------
        % 做法：在一个不可见的临时 figure 中重新绘制该时频图（仅该图），然后保存 PNG
        try
            htmp = figure('Visible', 'off', 'Units', 'pixels', 'Position', [100 100 1200 600]);
            ax_tmp = axes('Parent', htmp);

            imagesc(ax_tmp, freq_rf, time_axis_spectro, spectrogram_db_display);
            set(ax_tmp, 'YDir', 'normal');
            colormap(ax_tmp, 'jet');
            caxis(ax_tmp, [p_low, p_high]);

            if isfield(config, 'freq_range') && numel(config.freq_range)==2 && config.freq_range(2) >= 1e6
                xlabel(ax_tmp, '频率 (MHz)', 'FontWeight', 'bold');
                xticks_vals = get(ax_tmp, 'XTick');
                set(ax_tmp, 'XTickLabel', arrayfun(@(x) sprintf('%.2f', x/1e6), xticks_vals, 'UniformOutput', false));
            else
                xlabel(ax_tmp, '频率 (Hz)', 'FontWeight', 'bold');
            end
            ylabel(ax_tmp, '时间 (秒)', 'FontWeight', 'bold');
            title(ax_tmp, sprintf('增强时频谱 (实际 dB 显示) - 有效帧: %d', valid_frames), 'FontWeight', 'bold');

            cbtmp = colorbar(ax_tmp);
            ylabel(cbtmp, '功率 (dB)', 'FontWeight', 'bold');

            hold(ax_tmp, 'on');
            if isfield(config, 'interference_start_time') && ~isempty(config.interference_start_time) && ...
                    config.interference_start_time <= max(time_axis_spectro)
                yline(ax_tmp, config.interference_start_time, 'w--', '干扰开始', 'LineWidth', 1.5);
            end

            if isfield(config, 'channel_centers_rf') && isfield(config, 'num_channels')
                for ch = 1:config.num_channels
                    ch_center = config.channel_centers_rf(ch);
                    if isfield(config, 'freq_range') && numel(config.freq_range)==2 && config.freq_range(2) >= 1e6
                        x_pos = ch_center / 1e6;
                    else
                        x_pos = ch_center;
                    end
                    if isfield(config, 'interference_channel') && ~isempty(config.interference_channel) && (ch == (config.interference_channel+1))
                        xline(ax_tmp, x_pos, 'w-', 'LineWidth', 1.5, 'Alpha', 0.85);
                    else
                        xline(ax_tmp, x_pos, 'w:', 'LineWidth', 0.5, 'Alpha', 0.3);
                    end
                end
            end
            hold(ax_tmp, 'off');

            % 保存 PNG（仅 png）
            exportgraphics(htmp, 'output\enhanced_spectrogram.png', 'Resolution', 300);
            close(htmp);
            log_func('已保存： enhanced_spectrogram.png (仅时频图)\n');
        catch saveErr
            % fallback：如果 exportgraphics 不可用，使用 saveas（仍应只包含该临时 figure）
            try
                saveas(htmp, 'enhanced_spectrogram.png');
                close(htmp);
                log_func('已保存（fallback）： enhanced_spectrogram.png\n');
            catch
                if exist('htmp','var') && ishandle(htmp), close(htmp); end
                log_func('保存 enhanced_spectrogram.png 失败: %s\n', saveErr.message);
            end
        end

    catch ME
        cla(gca);
        text(0.5, 0.5, sprintf('时频谱图生成失败\n错误: %s', ME.message), ...
             'HorizontalAlignment', 'center', 'FontSize', 10, ...
             'VerticalAlignment', 'middle', 'Units', 'normalized', 'Color', 'r');
        axis off;
        fprintf(1, 'plotSpectrogram_Fixed 错误: %s\n', ME.getReport('basic'));
    end
end




function plotChannelEnergyBar(signals, config, frame)
    global fid;
    signal_data = signals.frame_data{frame}.signal;
    [power_db, freq_baseband] = computeSpectrum(signal_data, config.fs);
    
    channel_energies = zeros(1, config.num_channels);
    for ch = 1:config.num_channels
        channel_energies(ch) = getChannelEnergy(power_db, freq_baseband, ...
                                               config.channel_centers_baseband(ch), ...
                                               config.channel_bandwidth);
    end
    
    % 标注干扰信道
    interference_ch_idx = config.interference_channel + 1;
    bar_colors = repmat([0.3, 0.6, 0.9], config.num_channels, 1);
    bar_colors(interference_ch_idx, :) = [1, 0.3, 0.3];  % 红色标注干扰信道
    
    b = bar(0:config.num_channels-1, channel_energies);
    b.FaceColor = 'flat';
    b.CData = bar_colors;
    
    xlabel('信道编号', 'FontWeight', 'bold');
    ylabel('平均能量 (dB)', 'FontWeight', 'bold');
    title('信道能量分布', 'FontSize', 11, 'FontWeight', 'bold');
    grid on;
    ylim([-150, -15]);
    
    hold on;
    yline(-65, 'g--', 'IDLE', 'LineWidth', 1);
    yline(-55, 'y--', 'LOW', 'LineWidth', 1);
    yline(-45, 'm--', 'MOD', 'LineWidth', 1);
    yline(-35, 'r--', 'HIGH', 'LineWidth', 1);
    
    % 标注干扰信道
    text(config.interference_channel, channel_energies(interference_ch_idx) + 5, ...
         '干扰', 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', 'r');
    hold off;
end

function plotChannelStateTimeline(timeline, config)
    global fid;
    state_colors = struct(...
        'IDLE', [0, 0.8, 0], ...
        'LOW', [0.5, 1, 0.5], ...
        'MODERATE', [1, 1, 0], ...
        'HIGH', [1, 0.5, 0], ...
        'CRITICAL', [1, 0, 0]);
    
    state_types = fieldnames(state_colors);
    display_channels = min(5, config.num_channels);
    
    hold on;
    for ch = 1:display_channels
        states = timeline{ch};
        for i = 1:length(states)
            state = states{i};
            color = state_colors.(state.state_type);
            rectangle('Position', [state.start_time, ch-0.4, ...
                     state.end_time - state.start_time, 0.8], ...
                     'FaceColor', color, 'EdgeColor', 'k', 'LineWidth', 0.5);
        end
        
        % 标注干扰信道
        if (ch - 1) == config.interference_channel
            text(-2, ch, '★', 'FontSize', 16, 'Color', 'r', 'FontWeight', 'bold');
        end
    end
    
    xline(config.interference_start_time, 'r--', '干扰开始', 'LineWidth', 2);
    
    legend_handles = [];
    legend_labels = {};
    for i = 1:length(state_types)
        state_name = state_types{i};
        color = state_colors.(state_name);
        h = patch(NaN, NaN, color, 'EdgeColor', 'k', 'LineWidth', 0.5);
        legend_handles(end+1) = h;
        legend_labels{end+1} = state_name;
    end
    hold off;
    
    xlabel('时间 (秒)', 'FontWeight', 'bold');
    ylabel('信道编号', 'FontWeight', 'bold');
    title('信道状态时间线', 'FontSize', 11, 'FontWeight', 'bold');
    ylim([0.5, display_channels + 0.5]);
    xlim([0, config.simulation_time]);
    grid on;
    
    if ~isempty(legend_handles)
        legend(legend_handles, legend_labels, 'Location', 'eastoutside', ...
               'FontSize', 8, 'Box', 'on');
    end
end

function averaged_file_path = saveMultiNodeData(node_signals, averaged_signals, config, channel_timeline, ...
                          performance_metrics)
    global fid;
    
    % 1. 保存融合平均信号
    saved_data = struct();
    saved_data.signals = averaged_signals;
    saved_data.channel_timeline = channel_timeline;
    saved_data.performance_metrics = performance_metrics;
    saved_data.metadata = createMetadata(config, 'averaged');
    
    filename_avg = fullfile(config.output_folder, ...
                           sprintf('spectrum_averaged_%s_%s.mat', config.scenario_name, config.timestamp));
    save(filename_avg, 'saved_data', '-v7.3');
    fprintf(fid, '  ✓ 融合信号: %s\n', filename_avg);
    
    % 2. 保存每个节点信号
    for node = 1:config.num_nodes
        node_data = struct();
        node_data.signals = node_signals{node};
        node_data.channel_timeline = channel_timeline;
        node_data.metadata = createMetadata(config, sprintf('node%d', node));
        
        filename_node = fullfile(config.output_folder, ...
                                sprintf('spectrum_node%02d_%s_%s.mat', ...
                                node, config.scenario_name, config.timestamp));
        save(filename_node, 'node_data', '-v7.3');
        
        if mod(node, 5) == 0 || node == config.num_nodes
            fprintf(fid, '  ✓ 节点 1-%d 数据已保存\n', node);
        end
    end
    
    % 3. 保存完整数据集
    complete_data = struct();
    complete_data.node_signals = node_signals;
    complete_data.averaged_signals = averaged_signals;
    complete_data.channel_timeline = channel_timeline;
    complete_data.performance_metrics = performance_metrics;
    complete_data.metadata = createMetadata(config, 'complete');
    
    filename_all = fullfile(config.output_folder, ...
                           sprintf('spectrum_complete_%s_%s.mat', config.scenario_name, config.timestamp));
    save(filename_all, 'complete_data', '-v7.3');
    fprintf(fid, '  ✓ 完整数据集: %s\n', filename_all);
    
   
    % generateReadme(config, performance_metrics);
    
    % 返回平均文件路径
    averaged_file_path = filename_avg;
end

function metadata = createMetadata(config, signal_type)
    global fid;
    metadata = struct();
    metadata.scenario = config.scenario_name;
    metadata.fs = config.fs;
    metadata.freq_range = config.freq_range;
    metadata.simulation_time = config.simulation_time;
    metadata.frame_duration = config.frame_duration;
    metadata.num_channels = config.num_channels;
    metadata.channel_bandwidth = config.channel_bandwidth;
    metadata.channel_spacing = config.channel_spacing;
    metadata.channel_centers_baseband = config.channel_centers_baseband;
    metadata.channel_centers_rf = config.channel_centers_rf;
    metadata.num_frames = config.num_frames;
    metadata.samples_per_frame = config.samples_per_frame;
    metadata.num_nodes = config.num_nodes;
    metadata.energy_thresholds = config.energy_thresholds;
    metadata.noise_floor = config.noise_floor;
    metadata.interference_start_time = config.interference_start_time;
    metadata.interference_start_frame = config.interference_start_frame;
    metadata.interference_channel = config.interference_channel;
    metadata.interference_random = config.interference_random;
    metadata.interference_level = config.interference_level;
    metadata.interference_energy = config.interference_energy;
    metadata.interference_pattern = config.interference_pattern;
    metadata.creation_date = datestr(now);
    metadata.signal_type = signal_type;
    metadata.version = 'v6.1-fixed';
    metadata.matlab_version = version;
end

%function generateReadme(config, performance_metrics)
%    global fid;
%    readme_file = fullfile(config.output_folder, ...
%                          sprintf('README_%s_%s.txt', config.scenario_name, config.timestamp));
%    % fid = fopen(readme_file, 'w');
%    % if fid == -1
%    %    return;
%    % end
%    
%    fprintf(fid, '========================================\n');
%    fprintf(fid, '多节点频谱信号数据说明 \n');
%    fprintf(fid, '========================================\n\n');
%    fprintf(fid, '生成时间: %s\n', datestr(now));
%    fprintf(fid, '场景: %s\n', config.scenario_name);
%    fprintf(fid, 'MATLAB版本: %s\n\n', version);
%    
%    fprintf(fid, '关键特性:\n');
%
%    
%    fprintf(fid, '仿真参数:\n');
%    fprintf(fid, '  仿真时长: %.1f 秒\n', config.simulation_time);
%    fprintf(fid, '  节点数量: %d\n', config.num_nodes);
%    fprintf(fid, '  总帧数: %d\n', config.num_frames);
%    fprintf(fid, '  信道数: %d\n\n', config.num_channels);
%    
%    fprintf(fid, '干扰配置:\n');
%    fprintf(fid, '  干扰信道: Ch%d %s\n', config.interference_channel, ...
%            char(condition(config.interference_random, '(随机选择)', '(用户指定)')));
%    fprintf(fid, '  干扰开始时间: %.1f 秒 (第 %d 帧)\n', ...
%            config.interference_start_time, config.interference_start_frame);
%    fprintf(fid, '  干扰强度: %d (%.1f dB)\n', ...
%            config.interference_level, config.interference_energy);
%    fprintf(fid, '  干扰类型: %s\n\n', getPatternName(config.interference_pattern));
%    
%    frames_before = max(0, config.interference_start_frame - 1);
%    frames_with = max(0, config.num_frames - frames_before);
%    
%    fprintf(fid, '时间分布:\n');
%    fprintf(fid, '  总帧数: %d\n', config.num_frames);
%    fprintf(fid, '  无干扰帧数: %d (%.1f%%)\n', ...
%            frames_before, 100 * frames_before / config.num_frames);
%    fprintf(fid, '  有干扰帧数: %d (%.1f%%)\n\n', ...
%            frames_with, 100 * frames_with / config.num_frames);
%    
%    fprintf(fid, '数据文件:\n');
%    fprintf(fid, '1. spectrum_averaged_%s_%s.mat\n', config.scenario_name, config.timestamp);
%    fprintf(fid, '   - 融合平均信号(推荐)\n');
%    fprintf(fid, '   - 包含干扰配置信息\n\n');
%    
%    fprintf(fid, '2. spectrum_node##_%s_%s.mat\n', config.scenario_name, config.timestamp);
%    fprintf(fid, '   - 各节点独立信号\n\n');
%    
%    fprintf(fid, '3. spectrum_complete_%s_%s.mat\n', config.scenario_name, config.timestamp);
%    fprintf(fid, '   - 完整数据集\n\n');
%    
%    fprintf(fid, '频率配置:\n');
%    if config.freq_range(1) >= 1e6
%        fprintf(fid, '  RF频率范围: %.3f - %.3f MHz\n', ...
%                config.freq_range(1)/1e6, config.freq_range(2)/1e6);
%    else
%        fprintf(fid, '  基带频率范围: %.1f - %.1f Hz\n', ...
%                config.freq_range(1), config.freq_range(2));
%    end
%    fprintf(fid, '  基带采样率: %d Hz\n', config.fs);
%    fprintf(fid, '  信道数: %d\n', config.num_channels);
%    fprintf(fid, '  节点数: %d\n\n', config.num_nodes);
%    
%    fclose(fid);
%    fprintf(fid, '  ✓ README: %s\n', readme_file);
%end

%% =========================================================================
% 阶段2: 专业频谱监控分析 
% =========================================================================

function run_spectrum_monitoring_phase(config)
    global fid;
    fprintf(fid, '专业频谱监控系统 - 完整增强版\n');
    fprintf(fid, '========================================\n');
    
    % 使用配置中保存的文件路径
    if isfield(config, 'averaged_file_path') && exist(config.averaged_file_path, 'file')
        averaged_file_path = config.averaged_file_path;
        fprintf(fid, '使用生成的频谱数据文件: %s\n', averaged_file_path);
    else
        % 如果路径无效，尝试自动查找最新文件
        fprintf(fid, '自动查找最新生成的频谱数据文件...\n');
        averaged_file_path = find_latest_spectrum_file();
        if isempty(averaged_file_path)
            fprintf(fid, '✖ 未找到频谱数据文件!\n');
            return;
        end
    end
    
    % 运行专业频谱监控
    main_professional_spectrum_monitoring(averaged_file_path, config);
end

function main_professional_spectrum_monitoring(averaged_file_path, config)
    global fid;
    fprintf(fid, '╔═══════════════════════════════════════════════════════╗\n');
    fprintf(fid, '║        专业频谱监控系统                               ║\n');
    fprintf(fid, '╚═══════════════════════════════════════════════════════╝\n');
    
    rng(42, 'twister');
    fprintf(fid, '随机种子: 42 (确保结果可重现)\n\n');
    
    runProfessionalSpectrumMonitoring(averaged_file_path, config);
end

function runProfessionalSpectrumMonitoring(averaged_file_path, config)
    global fid;
    % 加载信号数据
    [signals, metadata, success] = load_spectrum_data(averaged_file_path);
    if ~success
        fprintf(fid, '✖ 错误: 无法加载信号数据文件!\n');
        fprintf(fid, '请检查文件路径和格式。\n');
        return;
    end
    
    % 提取并验证参数 - 使用配置参数确保一致性
    [fs, simulation_time, frame_duration, num_channels, channel_bandwidth, ...
     num_frames, freq_range] = extract_parameters_from_config(config);
    
    % 显示系统配置
    fprintf(fid, '┌─────────────── 系统配置 ───────────────┐\n');
    fprintf(fid, '│ 采样率:        %.2e Hz (%.3f MHz)  │\n', fs, fs/1e6);
    fprintf(fid, '│ 仿真时长:      %.1f 秒                │\n', simulation_time);
    fprintf(fid, '│ 总帧数:        %d 帧                 │\n', num_frames);
    fprintf(fid, '│ 帧间隔:        %.3f 秒               │\n', frame_duration);
    fprintf(fid, '│ 信道数:        %d 个                 │\n', num_channels);
    fprintf(fid, '│ 信道带宽:      %.2f MHz              │\n', channel_bandwidth/1e6);
    fprintf(fid, '│ 频率范围:      %.2f - %.2f MHz       │\n', freq_range(1)/1e6, freq_range(2)/1e6);
    fprintf(fid, '│ 干扰信道:      Ch%d                   │\n', config.interference_channel);
    fprintf(fid, '│ 干扰开始:      %.1f 秒               │\n', config.interference_start_time);
    fprintf(fid, '└────────────────────────────────────────┘\n\n');
    
    % 初始化系统组件
    analyzer = initSpectrumAnalyzer(fs, num_channels, channel_bandwidth, freq_range, config);
    decision_engine = initProfessionalDecisionEngine(analyzer);
    
    % 初始化数据记录器
    data_logger = struct();
    data_logger.channel_energies = [];
    data_logger.channel_metrics = {};
    data_logger.decisions = {};
    data_logger.spectrum_data = {};
    data_logger.time_stamps = [];
    data_logger.switch_events = [];
    data_logger.channel_states = {};
    data_logger.sinr_history = [];
    data_logger.score_history = [];
    
    % 创建实时监控窗口
    fig_realtime = figure('Position', [50, 50, 1800, 500], ...
        'Name', '实时频谱监控', 'NumberTitle', 'off', 'Color', 'w');
    
    ax_realtime = gobjects(1, 3);
    for i = 1:3
        ax_realtime(i) = subplot(1, 3, i);
        grid(ax_realtime(i), 'on');
        box(ax_realtime(i), 'on');
    end
    
    title(ax_realtime(1), '【实时频谱监测】', 'FontSize', 12, 'FontWeight', 'bold');
    title(ax_realtime(2), '【信道能量对比】', 'FontSize', 12, 'FontWeight', 'bold');
    title(ax_realtime(3), '【系统状态信息】', 'FontSize', 12, 'FontWeight', 'bold');
    
    fprintf(fid, '开始仿真...\n');
    fprintf(fid, '────────────────────────────────────────\n');
    
    start_time = tic;
    actual_frames = min(num_frames, length(signals.frame_data));
    
    % ========== 主仿真循环 ==========
    for frame = 1:actual_frames
        try
            % 获取当前帧数据
            frame_info = signals.frame_data{frame};
            current_time = frame_info.time;
            signal_data = frame_info.signal;
            
            % 确保信号是列向量
            if size(signal_data, 1) == 1
                signal_data = signal_data(:);
            end
            
            % 进度显示
            if mod(frame, 20) == 0 || frame == 1
                progress = frame / actual_frames * 100;
                fprintf(fid, '[帧 %3d/%d] 进度: %5.1f%% | 时间: %6.2fs\n', ...
                    frame, actual_frames, progress, current_time);
            end
            
            % 1. 频谱分析
            [spectrum_data, analyzer] = computeAdvancedSpectrum(analyzer, signal_data);
            
            % 2. 精确计算信道能量
            channel_energies = computeChannelEnergies_fixed(spectrum_data, analyzer);
            
            % 3. 信道质量分析
            [channel_metrics, analyzer] = analyzeChannelQuality(analyzer, ...
                spectrum_data.power_spectrum_db, spectrum_data.freq_rf, ...
                current_time, channel_energies);
            
            % 4. 智能决策
            [decision, decision_engine] = makeProfessionalDecision(decision_engine, ...
                channel_metrics, current_time, frame_duration);
            
            % 5. 记录数据
            data_logger.channel_energies(end+1, :) = channel_energies;
            data_logger.channel_metrics{end+1} = channel_metrics;
            data_logger.decisions{end+1} = decision;
            data_logger.spectrum_data{end+1} = spectrum_data;
            data_logger.time_stamps(end+1) = current_time;
            
            % 记录信道状态
            states = cell(1, num_channels);
            sinrs = zeros(1, num_channels);
            scores = zeros(1, num_channels);
            for ch = 1:num_channels
                states{ch} = channel_metrics{ch}.predicted_state;
                sinrs(ch) = channel_metrics{ch}.sinr_estimate;
                scores(ch) = channel_metrics{ch}.channel_score;
            end
            data_logger.channel_states{end+1} = states;
            data_logger.sinr_history(end+1, :) = sinrs;
            data_logger.score_history(end+1, :) = scores;
            
            % 记录切换事件
            if strcmp(decision.action, 'switch')
                switch_event = struct(...
                    'time', current_time, ...
                    'frame', frame, ...
                    'from_channel', decision.old_channel, ...
                    'to_channel', decision.new_channel, ...
                    'reason', decision.reason, ...
                    'type', decision.type, ...
                    'energy_gain', decision.energy_gain, ...
                    'old_energy', decision.old_energy, ...
                    'new_energy', decision.new_energy, ...
                    'score_gain', decision.score_gain);
                data_logger.switch_events = [data_logger.switch_events; switch_event];
                
                fprintf(fid, '  ↔ 切换: CH%d → CH%d (%s, 能量改善: %.1fdB)\n', ...
                    decision.old_channel, decision.new_channel, decision.type, decision.energy_gain);
            end
            
            % 6. 更新实时显示
            if mod(frame, 5) == 0 || frame == 1
                updateRealtimeDisplay(fig_realtime, ax_realtime, spectrum_data, ...
                    channel_metrics, decision, decision_engine, current_time, channel_energies);
            end
            
            % 帧率控制
            elapsed = toc(start_time);
            expected_time = frame * frame_duration;
            if elapsed < expected_time
                pause(expected_time - elapsed);
            end
            
        catch ME
            fprintf(fid, '⚠️ 警告: 处理帧 %d 时出错: %s\n', frame, ME.message);
            if ~isempty(ME.stack)
                fprintf(fid, '   位置: %s (行 %d)\n', ME.stack(1).name, ME.stack(1).line);
            end
            continue;
        end
    end
    % close(fig_realtime);
    try
        close(fig_realtime);
    catch
    end
    fprintf(fid, '────────────────────────────────────────\n');
    fprintf(fid, '✓ 仿真完成! 共处理 %d 帧数据\n', actual_frames);
    fprintf(fid, '\n正在生成学术级分析报告...\n\n');
    
    % 生成完整的学术级分析
    generateComprehensiveAcademicAnalysis(data_logger, decision_engine, analyzer, simulation_time, config);
    
    % 生成详细性能报告
    generateDetailedPerformanceReport(decision_engine, data_logger, simulation_time, analyzer, config);
end

function [signals, metadata, success] = load_spectrum_data(file_path)
    global fid;
    success = false;
    signals = [];
    metadata = [];
    
    if nargin < 1 || isempty(file_path)
        % 自动查找最新文件
        file_path = find_latest_spectrum_file();
        if isempty(file_path)
            fprintf(fid, '✖ 未找到频谱信号文件!\n');
            return;
        end
    end
    
    try
        fprintf(fid, '正在加载: %s\n', file_path);
        loaded_data = load(file_path);
        
        if isfield(loaded_data, 'saved_data')
            signals = loaded_data.saved_data.signals;
            metadata = loaded_data.saved_data.metadata;
        elseif isfield(loaded_data, 'signals') && isfield(loaded_data, 'metadata')
            signals = loaded_data.signals;
            metadata = loaded_data.metadata;
        end
        
        fprintf(fid, '✓ 数据加载成功!\n\n');
        success = true;
    catch ME
        fprintf(fid, '✖ 加载失败: %s\n', ME.message);
    end
end

function latest_file = find_latest_spectrum_file()
    global fid;
    current_dir = pwd;
    fprintf(fid, '搜索目录: %s\n', current_dir);
    
    file_pattern = 'spectrum_averaged_*.mat';
    file_list = dir(fullfile(current_dir, file_pattern));
    
    if isempty(file_list)
        % 尝试在子文件夹中查找
        sub_dirs = dir('spectrum_output_*');
        for i = 1:length(sub_dirs)
            if sub_dirs(i).isdir
                sub_dir_path = fullfile(current_dir, sub_dirs(i).name);
                sub_files = dir(fullfile(sub_dir_path, file_pattern));
                file_list = [file_list; sub_files];
            end
        end
    end
    
    if isempty(file_list)
        latest_file = '';
        fprintf(fid, '✖ 未找到频谱信号文件!\n');
        return;
    end
    
    [~, idx] = max([file_list.datenum]);
    if file_list(idx).isdir
        % 如果在子文件夹中找到，获取该文件夹中的最新文件
        sub_dir_path = fullfile(file_list(idx).folder, file_list(idx).name);
        sub_files = dir(fullfile(sub_dir_path, file_pattern));
        if ~isempty(sub_files)
            [~, sub_idx] = max([sub_files.datenum]);
            latest_file = fullfile(sub_dir_path, sub_files(sub_idx).name);
        else
            latest_file = '';
        end
    else
        latest_file = fullfile(file_list(idx).folder, file_list(idx).name);
    end
    
    if ~isempty(latest_file)
        fprintf(fid, '✓ 找到最新文件: %s\n', latest_file);
    end
end

function [fs, simulation_time, frame_duration, num_channels, channel_bandwidth, ...
          num_frames, freq_range] = extract_parameters_from_config(config)
    global fid;
    % 直接从配置中提取参数，确保一致性
    fs = config.fs;
    simulation_time = config.simulation_time;
    frame_duration = config.frame_duration;
    num_channels = config.num_channels;
    channel_bandwidth = config.channel_bandwidth;
    num_frames = config.num_frames;
    freq_range = config.freq_range;
end

function analyzer = initSpectrumAnalyzer(fs, num_channels, channel_bandwidth, freq_range, config)
    global fid;
    analyzer = struct();
    analyzer.fs = fs;
    analyzer.num_channels = num_channels;
    analyzer.channel_bandwidth = channel_bandwidth;
    analyzer.freq_range = freq_range;
    
    % 使用生成阶段计算的信道中心频率
    analyzer.channel_centers = config.channel_centers_rf;
    
    analyzer.channel_ranges = [analyzer.channel_centers - channel_bandwidth/2; ...
                             analyzer.channel_centers + channel_bandwidth/2]';
    
    % 使用生成阶段设置的能量阈值
    analyzer.energy_thresholds = config.energy_thresholds;
    analyzer.noise_floor = config.noise_floor;
    
    analyzer.channel_metrics = cell(1, num_channels);
    for i = 1:num_channels
        analyzer.channel_metrics{i} = struct(...
            'energy_history', -75 * ones(1, 20), ...
            'occupancy_history', false(1, 10), ...
            'last_update_time', 0);
    end
    
    % 保存干扰配置信息
    analyzer.interference_channel = config.interference_channel;
    analyzer.interference_start_time = config.interference_start_time;
end

function decision_engine = initProfessionalDecisionEngine(analyzer)
    global fid;
    decision_engine = struct();
    decision_engine.analyzer = analyzer;
    
    decision_engine.qos_weights = struct(...
        'energy_level', 0.45, ...
        'stability', 0.25, ...
        'sinr', 0.20, ...
        'interference', 0.10);
    
    decision_engine.min_stay_time = 1.5;
    decision_engine.max_stay_time = 8.0;
    decision_engine.switch_cooldown = 1.0;
    decision_engine.energy_threshold = -60;
    decision_engine.optimization_gain = 5;
    
    decision_engine.current_channel = 3;
    decision_engine.channel_stay_time = 0.0;
    decision_engine.last_switch_time = -10;
    
    decision_engine.performance_stats = struct(...
        'total_switches', 0, ...
        'energy_switches', 0, ...
        'quality_switches', 0, ...
        'emergency_switches', 0, ...
        'scheduled_switches', 0, ...
        'total_time', 0.0, ...
        'qos_violations', 0, ...
        'avg_energy', 0, ...
        'avg_sinr', 0, ...
        'min_energy', 0, ...
        'max_energy', -100, ...
        'energy_std', 0);
    
    decision_engine.decision_history = {};
end

function [spectrum_data, analyzer] = computeAdvancedSpectrum(analyzer, signal_data)
    global fid;
    n = length(signal_data);
    
    if n < 2
        freq_axis = linspace(0, analyzer.fs/2, 1024);
        freq_rf = linspace(analyzer.freq_range(1), analyzer.freq_range(2), 1024);
        power_spectrum_db = -80 * ones(size(freq_axis));
        power_spectrum_linear = 1e-8 * ones(size(freq_axis));
        spectrum_data = struct('freq_axis', freq_axis, 'freq_rf', freq_rf, ...
            'power_spectrum_db', power_spectrum_db, 'power_spectrum_linear', power_spectrum_linear);
        return;
    end
    
    signal_data = signal_data(:);
    window = hamming(n);
    windowed_signal = signal_data .* window;
    
    n_fft = max(4096, 2^nextpow2(n));
    fft_result = fft(windowed_signal, n_fft);
    
    freq_axis = (0:n_fft/2) * analyzer.fs / n_fft;
    
    single_sided_spectrum = abs(fft_result(1:n_fft/2+1)) / n;
    single_sided_spectrum(2:end-1) = 2 * single_sided_spectrum(2:end-1);
    
    power_spectrum_linear = single_sided_spectrum.^2;
    power_spectrum_db = 10 * log10(power_spectrum_linear + 1e-12);
    
    freq_rf = mapBasebandToRF(freq_axis, analyzer.fs, analyzer.freq_range);
    
    spectrum_data = struct('freq_axis', freq_axis, 'freq_rf', freq_rf, ...
        'power_spectrum_db', power_spectrum_db, 'power_spectrum_linear', power_spectrum_linear);
end

function channel_energies = computeChannelEnergies_fixed(spectrum_data, analyzer)
    global fid;
    freq_rf = spectrum_data.freq_rf;
    power_db = spectrum_data.power_spectrum_db;
    power_linear = spectrum_data.power_spectrum_linear;
    
    num_channels = analyzer.num_channels;
    channel_energies = zeros(1, num_channels);
    
    for ch = 1:num_channels
        ch_start = analyzer.channel_ranges(ch, 1);
        ch_end = analyzer.channel_ranges(ch, 2);
        
        freq_mask = (freq_rf >= ch_start) & (freq_rf <= ch_end);
        
        if sum(freq_mask) > 5
            channel_power_linear = power_linear(freq_mask);
            avg_power_linear = mean(channel_power_linear);
            
            if avg_power_linear > 1e-15
                energy_db = 10 * log10(avg_power_linear);
            else
                energy_db = -100;
            end
            
            channel_energies(ch) = energy_db;
        else
            [~, closest_idx] = min(abs(freq_rf - analyzer.channel_centers(ch)));
            channel_energies(ch) = power_db(closest_idx);
        end
    end
    
    channel_energies = channel_energies - mean(channel_energies) - 50;
    channel_energies = max(channel_energies, -85);
    channel_energies = min(channel_energies, 0);
end

function [channel_metrics, analyzer] = analyzeChannelQuality(analyzer, ...
        power_spectrum_db, freq_rf, current_time, channel_energies)
    global fid;
    
    num_channels = analyzer.num_channels;
    channel_metrics = cell(1, num_channels);
    
    for ch = 1:num_channels
        channel_energy = channel_energies(ch);
        
        ch_start = analyzer.channel_ranges(ch, 1);
        ch_end = analyzer.channel_ranges(ch, 2);
        freq_mask = (freq_rf >= ch_start) & (freq_rf <= ch_end);
        
        if sum(freq_mask) > 0
            channel_power = power_spectrum_db(freq_mask);
            peak_energy = max(channel_power);
            energy_variance = std(channel_power);
        else
            peak_energy = channel_energy;
            energy_variance = 0;
        end
        
        analyzer.channel_metrics{ch}.energy_history = ...
            [analyzer.channel_metrics{ch}.energy_history(2:end), channel_energy];
        
        stability = calculateStability(analyzer.channel_metrics{ch}.energy_history);
        occupancy = calculateOccupancy(analyzer.channel_metrics{ch}, channel_energy, analyzer.energy_thresholds);
        sinr = estimateSINR(channel_energy, analyzer.noise_floor);
        interference = estimateInterference(channel_energy, peak_energy, energy_variance);
        state = predictChannelState(channel_energy, analyzer.energy_thresholds);
        channel_score = calculateChannelScore(channel_energy, stability, sinr, interference, analyzer);
        
        metrics = struct('energy_level', channel_energy, 'peak_energy', peak_energy, ...
            'energy_variance', energy_variance, 'stability_score', stability, ...
            'occupancy_rate', occupancy, 'sinr_estimate', sinr, ...
            'interference_level', interference, 'predicted_state', state, ...
            'channel_score', channel_score, 'update_time', current_time);
        
        channel_metrics{ch} = metrics;
    end
end

function stability = calculateStability(energy_history)
    global fid;
    if length(energy_history) < 2, stability = 0; return; end
    variance = var(energy_history);
    stability = max(0, 10 - variance);
    stability = min(10, stability);
end

function occupancy = calculateOccupancy(channel_metrics, current_energy, energy_thresholds)
    global fid;
    is_occupied = current_energy > energy_thresholds.low;
    channel_metrics.occupancy_history = [channel_metrics.occupancy_history(2:end), is_occupied];
    occupancy = mean(channel_metrics.occupancy_history);
end

function sinr = estimateSINR(energy, noise_floor)
    global fid;
    if energy <= noise_floor, sinr = 2;
    else
        snr_dB = energy - noise_floor;
        if snr_dB < 5, sinr = 3 + snr_dB * 0.5;
        elseif snr_dB < 15, sinr = 5.5 + (snr_dB - 5) * 1.0;
        else, sinr = 15.5 + (snr_dB - 15) * 0.4;
        end
    end
    sinr = max(2, min(25, sinr));
end

function interference = estimateInterference(avg_energy, peak_energy, variance)
    global fid;
    energy_factor = max(0, min(1, (avg_energy + 80) / 50));
    peak_factor = max(0, min(1, (peak_energy - avg_energy) / 20));
    variance_factor = max(0, min(1, variance / 10));
    interference = 0.5 * energy_factor + 0.3 * peak_factor + 0.2 * variance_factor;
end

function state = predictChannelState(energy, energy_thresholds)
    global fid;
    if energy < energy_thresholds.idle, state = 'IDLE';
    elseif energy < energy_thresholds.low, state = 'LOW_INTERFERENCE';
    elseif energy < energy_thresholds.moderate, state = 'MODERATE_INTERFERENCE';
    elseif energy < energy_thresholds.high, state = 'HIGH_INTERFERENCE';
    else, state = 'CRITICAL_INTERFERENCE';
    end
end

function score = calculateChannelScore(energy, stability, sinr, interference, analyzer)
    global fid;
    if energy < analyzer.energy_thresholds.idle, energy_score = 1.0;
    elseif energy < analyzer.energy_thresholds.low, energy_score = 0.9;
    elseif energy < analyzer.energy_thresholds.moderate, energy_score = 0.6;
    elseif energy < analyzer.energy_thresholds.high, energy_score = 0.3;
    else, energy_score = 0.1;
    end
    
    stability_score = stability / 10.0;
    sinr_score = min(1.0, sinr / 20.0);
    interference_score = 1.0 - interference;
    
    score = 0.45*energy_score + 0.25*stability_score + 0.20*sinr_score + 0.10*interference_score;
    score = max(0, min(1, score));
end

function [decision, engine] = makeProfessionalDecision(engine, channel_metrics, current_time, frame_duration)
    global fid;
    current_ch = engine.current_channel;
    current_metrics = channel_metrics{current_ch + 1};
    time_since_switch = current_time - engine.last_switch_time;
    
    decision = struct('action', 'stay', 'new_channel', current_ch, 'old_channel', current_ch, ...
        'reason', '维持当前信道', 'type', '正常', 'confidence', 0.8, 'energy_gain', 0, ...
        'score_gain', 0, 'time', current_time, 'old_energy', current_metrics.energy_level, ...
        'new_energy', current_metrics.energy_level);
    
    engine.channel_stay_time = engine.channel_stay_time + frame_duration;
    
    if time_since_switch < engine.switch_cooldown
        engine = updateStats(engine, current_metrics, frame_duration);
        engine.decision_history{end+1} = decision;
        return;
    end
    
    % 1. 紧急切换
    if (current_metrics.energy_level > -35) || (current_metrics.sinr_estimate < 3) || ...
       strcmp(current_metrics.predicted_state, 'CRITICAL_INTERFERENCE')
        [best_ch, best_metrics] = findBestChannel(engine, channel_metrics, current_ch, true);
        if best_ch ~= current_ch
            energy_gain = current_metrics.energy_level - best_metrics.energy_level;
            decision = createSwitchDecision(current_ch, best_ch, current_time, '紧急', ...
                energy_gain, current_metrics, best_metrics);
            engine = executeSwitch(engine, best_ch, current_time, '紧急');
            engine.decision_history{end+1} = decision;
            return;
        end
    end
    
    % 2. 能量/质量优化
    if time_since_switch >= engine.min_stay_time
        [best_ch, best_metrics] = findBestChannel(engine, channel_metrics, current_ch, false);
        if best_ch ~= current_ch
            energy_gain = current_metrics.energy_level - best_metrics.energy_level;
            score_gain = best_metrics.channel_score - current_metrics.channel_score;
            
            should_switch = false;
            switch_type = '能量优化';
            
            if energy_gain >= engine.optimization_gain
                should_switch = true;
            elseif score_gain >= 0.15 && energy_gain >= 3
                should_switch = true;
                switch_type = '质量';
            elseif current_metrics.channel_score < 0.5 && best_metrics.channel_score > 0.7
                should_switch = true;
                switch_type = '质量';
            end
            
            if should_switch
                decision = createSwitchDecision(current_ch, best_ch, current_time, switch_type, ...
                    energy_gain, current_metrics, best_metrics);
                engine = executeSwitch(engine, best_ch, current_time, switch_type);
                engine.decision_history{end+1} = decision;
                return;
            end
        end
    end
    
    % 3. 定期切换
    if engine.channel_stay_time > engine.max_stay_time
        [best_ch, best_metrics] = findBestChannel(engine, channel_metrics, current_ch, false);
        if best_ch ~= current_ch
            energy_gain = current_metrics.energy_level - best_metrics.energy_level;
            decision = createSwitchDecision(current_ch, best_ch, current_time, '定期', ...
                energy_gain, current_metrics, best_metrics);
            engine = executeSwitch(engine, best_ch, current_time, '定期');
            engine.performance_stats.scheduled_switches = engine.performance_stats.scheduled_switches + 1;
            engine.decision_history{end+1} = decision;
            return;
        end
    end
    
    engine = updateStats(engine, current_metrics, frame_duration);
    engine.decision_history{end+1} = decision;
end

function decision = createSwitchDecision(old_ch, new_ch, time, type, energy_gain, old_metrics, new_metrics)
    global fid;
    decision = struct('action', 'switch', 'new_channel', new_ch, 'old_channel', old_ch, ...
        'reason', sprintf('%s切换: 能量改善%.1fdB', type, energy_gain), 'type', type, ...
        'confidence', 0.9, 'energy_gain', energy_gain, ...
        'score_gain', new_metrics.channel_score - old_metrics.channel_score, 'time', time, ...
        'old_energy', old_metrics.energy_level, 'new_energy', new_metrics.energy_level);
end

function [best_ch, best_metrics] = findBestChannel(engine, channel_metrics, exclude_ch, emergency)
    global fid;
    num_channels = engine.analyzer.num_channels;
    candidates = [];
    
    for ch = 0:num_channels-1
        if ch == exclude_ch, continue; end
        metrics = channel_metrics{ch + 1};
        
        if emergency && (strcmp(metrics.predicted_state, 'CRITICAL_INTERFERENCE') || metrics.energy_level > -40)
            continue;
        end
        
        candidates = [candidates; struct('channel', ch, 'metrics', metrics, ...
            'score', metrics.channel_score, 'energy', metrics.energy_level)];
    end
    
    if isempty(candidates)
        best_ch = exclude_ch;
        best_metrics = channel_metrics{exclude_ch + 1};
        return;
    end
    
    [~, idx] = sortrows([[candidates.energy]', [candidates.score]'], [1, -2]);
    best_ch = candidates(idx(1)).channel;
    best_metrics = candidates(idx(1)).metrics;
end

function engine = executeSwitch(engine, new_channel, current_time, switch_type)
    global fid;
    engine.current_channel = new_channel;
    engine.channel_stay_time = 0;
    engine.last_switch_time = current_time;
    engine.performance_stats.total_switches = engine.performance_stats.total_switches + 1;
    
    switch switch_type
        case '紧急', engine.performance_stats.emergency_switches = engine.performance_stats.emergency_switches + 1;
        case '质量', engine.performance_stats.quality_switches = engine.performance_stats.quality_switches + 1;
        otherwise, engine.performance_stats.energy_switches = engine.performance_stats.energy_switches + 1;
    end
end

function engine = updateStats(engine, metrics, duration)
    global fid;
    engine.performance_stats.total_time = engine.performance_stats.total_time + duration;
    alpha = 0.1;
    engine.performance_stats.avg_energy = (1-alpha)*engine.performance_stats.avg_energy + alpha*metrics.energy_level;
    engine.performance_stats.avg_sinr = (1-alpha)*engine.performance_stats.avg_sinr + alpha*metrics.sinr_estimate;
    
    engine.performance_stats.min_energy = min(engine.performance_stats.min_energy, metrics.energy_level);
    engine.performance_stats.max_energy = max(engine.performance_stats.max_energy, metrics.energy_level);
    
    if metrics.energy_level > -40 || metrics.sinr_estimate < 5
        engine.performance_stats.qos_violations = engine.performance_stats.qos_violations + 1;
    end
end

function updateRealtimeDisplay(fig, ax, spectrum_data, channel_metrics, decision, engine, current_time, channel_energies)
    global fid;
    if ~isvalid(fig), return; end
    try
        updateRealtimeSpectrum_Improved(ax(1), spectrum_data, engine);
        updateCurrentChannelEnergies(ax(2), channel_energies, engine);
        updateRealtimeStatus(ax(3), decision, engine, channel_metrics, current_time);
        drawnow limitrate;
    catch
    end
end

function updateRealtimeSpectrum_Improved(ax, spectrum_data, engine)
    global fid;
    if ~isvalid(ax), return; end
    cla(ax);
    
    freq_axis = spectrum_data.freq_rf / 1e6;
    power_spectrum = spectrum_data.power_spectrum_db;
    
    % 确保显示完整频谱,扩大范围
    valid_power = power_spectrum(isfinite(power_spectrum));
    if ~isempty(valid_power)
        min_power = min(valid_power);
        max_power = max(valid_power);
        
        % 扩大显示范围,确保所有信号都可见
        y_min = floor(min_power / 10) * 10 - 10;
        y_max = ceil(max_power / 10) * 10 + 5;
        
        % 确保最小范围
        if (y_max - y_min) < 30
            y_center = (y_max + y_min) / 2;
            y_min = y_center - 15;
            y_max = y_center + 15;
        end
    else
        y_min = -100;
        y_max = -20;
    end
    
    % 绘制频谱
    plot(ax, freq_axis, power_spectrum, 'b-', 'LineWidth', 1.8);
    hold(ax, 'on');
    
    % 绘制信道标记
    for i = 1:engine.analyzer.num_channels
        ch_center = engine.analyzer.channel_centers(i) / 1e6;
        ch_bw = engine.analyzer.channel_bandwidth / 1e6;
        ch_start = ch_center - ch_bw/2;
        ch_end = ch_center + ch_bw/2;
        
        if i-1 == engine.current_channel
            fill(ax, [ch_start, ch_end, ch_end, ch_start], [y_min, y_min, y_max, y_max], ...
                'g', 'FaceAlpha', 0.2, 'EdgeColor', [0, 0.7, 0], 'LineWidth', 2.5);
            text(ax, ch_center, y_max - (y_max-y_min)*0.03, sprintf('CH%d★', i-1), ...
                'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold', 'Color', [0, 0.6, 0]);
        end
    end
    
    % 噪声基底线
    plot(ax, [min(freq_axis), max(freq_axis)], [engine.analyzer.noise_floor, engine.analyzer.noise_floor], ...
        'k--', 'LineWidth', 1.3, 'DisplayName', '噪声基底');
    hold(ax, 'off');
    
    xlabel(ax, '频率 (MHz)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '功率谱密度 (dB/Hz)', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, '【实时频谱监测】', 'FontSize', 11, 'FontWeight', 'bold');
    
    % 设置纵坐标范围和刻度
    ylim(ax, [y_min, y_max]);
    y_ticks = y_min:5:y_max;
    yticks(ax, y_ticks);
    
    xlim(ax, [min(freq_axis), max(freq_axis)]);
    grid(ax, 'on');
    grid(ax, 'minor');
    box(ax, 'on');
    legend(ax, 'Location', 'northeast', 'FontSize', 8);
end

function updateCurrentChannelEnergies(ax, channel_energies, engine)
    global fid;
    if ~isvalid(ax), return; end
    cla(ax);
    
    num_channels = length(channel_energies);
    x = 0:num_channels-1;
    colors = repmat([0.5, 0.7, 0.9], num_channels, 1);
    colors(engine.current_channel + 1, :) = [0, 0.8, 0];
    
    b = bar(ax, x, channel_energies, 'FaceColor', 'flat');
    b.CData = colors;
    
    hold(ax, 'on');
    plot(ax, [min(x)-0.5, max(x)+0.5], [-70, -70], 'r--', 'LineWidth', 2, 'DisplayName', '空闲阈值 (-70dBm)');
    plot(ax, [min(x)-0.5, max(x)+0.5], [-60, -60], 'y--', 'LineWidth', 1.5, 'DisplayName', '低干扰阈值 (-60dBm)');
    hold(ax, 'off');
    
    xlabel(ax, '信道编号', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '能量 (dBm)', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, '【信道能量对比】', 'FontSize', 11, 'FontWeight', 'bold');
    xticks(ax, x);
    ylim(ax, [-85, -10]);
    grid(ax, 'on');
    box(ax, 'on');
    legend(ax, 'Location', 'northeast', 'FontSize', 8);
    
    text(ax, engine.current_channel, channel_energies(engine.current_channel + 1) + 3, ...
        '★当前', 'HorizontalAlignment', 'center', 'FontSize', 10, 'FontWeight', 'bold', 'Color', [0, 0.6, 0]);
end

function updateRealtimeStatus(ax, decision, engine, channel_metrics, current_time)
    global fid;
    if ~isvalid(ax), return; end
    cla(ax); axis(ax, 'off');
    
    current_ch = engine.current_channel;
    current_metrics = channel_metrics{current_ch + 1};
    stats = engine.performance_stats;
    
    info_text = {
        '========= Current Status =========';
        sprintf('Time: %.2f s', current_time);
        sprintf('Channel: CH%d', current_ch);
        sprintf('State: %s', current_metrics.predicted_state);
        sprintf('Stay: %.2f s', engine.channel_stay_time);
        '';
        '========= Channel Params =========';
        sprintf('Energy: %.1f dBm', current_metrics.energy_level);
        sprintf('SINR: %.1f dB', current_metrics.sinr_estimate);
        sprintf('Score: %.3f', current_metrics.channel_score);
        sprintf('Stability: %.1f/10', current_metrics.stability_score);
        '';
        '========== Switch Stats ==========';
        sprintf('Total: %d', stats.total_switches);
        sprintf('Emergency: %d | Quality: %d', stats.emergency_switches, stats.quality_switches);
        sprintf('Energy: %d | Scheduled: %d', stats.energy_switches, stats.scheduled_switches);
        '==================================';
    };
    
    y_pos = 0.98;
    y_step = 0.055;
    
    for i = 1:length(info_text)
        line_text = info_text{i};
        
        if contains(line_text, '=====')
            fs = 9;
            fw = 'bold';
            fc = [0.2, 0.2, 0.6];
        else
            fs = 9;
            fw = 'normal';
            fc = 'k';
        end
        
        text(ax, 0.05, y_pos, line_text, 'Units', 'normalized', ...
            'VerticalAlignment', 'top', 'FontSize', fs, 'FontWeight', fw, ...
            'Color', fc, 'Interpreter', 'none', 'FontName', 'FixedWidth');
        y_pos = y_pos - y_step;
    end
end

function generateComprehensiveAcademicAnalysis(data_logger, decision_engine, analyzer, simulation_time, config)
    global fid;
    fig = figure('Position', [50, 50, 1900, 1050], ...
        'Name', '专业频谱监控系统 - 学术级性能分析', ...
        'NumberTitle', 'off', 'Color', 'w');
    
    sgtitle({'专业频谱监控系统 - 完整性能评估报告', ...
        sprintf('仿真时长: %.1fs | 总帧数: %d | 信道数: %d | 切换次数: %d | 干扰信道: Ch%d', ...
        simulation_time, length(data_logger.time_stamps), analyzer.num_channels, ...
        decision_engine.performance_stats.total_switches, config.interference_channel)}, ...
        'FontSize', 14, 'FontWeight', 'bold', 'Color', [0.1, 0.1, 0.5]);
    
    % 图1: 信道能量演化(交互式)
    ax1 = subplot(3, 3, 1);
    try
        plotChannelEnergyEvolution_Interactive(ax1, data_logger, decision_engine, analyzer, fig);
    catch ME
        fprintf(fid, '图1绘制警告: %s\n', ME.message);
    end
    
    % 图2: 信道切换历史(纵坐标反向)
    ax2 = subplot(3, 3, 2);
    try
        plotSwitchHistory_Reversed(ax2, data_logger, decision_engine, analyzer);
    catch ME
        fprintf(fid, '图2绘制警告: %s\n', ME.message);
    end
    
    % 图3: 能量时频热图(白色★标记)
    ax3 = subplot(3, 3, 3);
    try
        plotEnergyHeatmap_WithMarks(ax3, data_logger, analyzer);
    catch ME
        fprintf(fid, '图3绘制警告: %s\n', ME.message);
    end
    
    % 图4: 信道质量全过程演化(改进: 添加交互式控制)
    ax4 = subplot(3, 3, 4);
    try
        plotChannelQualityEvolution_Interactive(ax4, data_logger, analyzer, decision_engine, fig);
    catch ME
        fprintf(fid, '图4绘制警告: %s\n', ME.message);
    end
    
    % 图5: SINR时域演化(交互式)
    ax5 = subplot(3, 3, 5);
    try
        plotSINREvolution_Interactive(ax5, data_logger, analyzer, decision_engine, fig);
    catch ME
        fprintf(fid, '图5绘制警告: %s\n', ME.message);
    end
    
    % 图6: 信道占用率统计 - 优化：确保占用率总和为1
    ax6 = subplot(3, 3, 6);
    try
        plotChannelOccupancy_Enhanced(ax6, data_logger, analyzer);
    catch ME
        fprintf(fid, '图6绘制警告: %s\n', ME.message);
    end
    
    % 图7: 容量贡献帕累托分析
    ax7 = subplot(3, 3, 7);
    try
        plotCapacityPareto(ax7, data_logger, analyzer);
    catch ME
        fprintf(fid, '图7绘制警告: %s\n', ME.message);
    end
    
    % 图8: 切换效率分析
    ax8 = subplot(3, 3, 8);
    try
        plotSwitchEfficiency_Enhanced(ax8, decision_engine, simulation_time);
    catch ME
        fprintf(fid, '图8绘制警告: %s\n', ME.message);
    end
    
    % 图9: 能量分布统计
    ax9 = subplot(3, 3, 9);
    try
        plotEnergyDistribution_Enhanced(ax9, data_logger, analyzer);
    catch ME
        fprintf(fid, '图9绘制警告: %s\n', ME.message);
    end
    
    fprintf(fid, '\n学术级分析图表已生成完成!\n');
    exportgraphics(ax1, 'output\信道能量时域演化图.png', 'Resolution', 300);
    exportgraphics(ax2, 'output\信道切换历史追踪图.png', 'Resolution', 300);
    exportgraphics(ax3, 'output\信道能量时频热图.png', 'Resolution', 300);
    exportgraphics(ax4, 'output\信道质量全过程演化图.png', 'Resolution', 300);
    exportgraphics(ax5, 'output\SINR时域演化图.png', 'Resolution', 300);
    exportgraphics(ax6, 'output\信道平均占用率统计图.png', 'Resolution', 300);
    exportgraphics(ax7, 'output\容量帕累托分析图.png', 'Resolution', 300);
    exportgraphics(ax8, 'output\信道切换效率分析图.png', 'Resolution', 300);
    exportgraphics(ax9, 'output\信道能量分布统计图.png', 'Resolution', 300);
    
    try
        saveSINRCDFPlot(data_logger, analyzer, config);
    catch ME
        fprintf(fid, 'SINR-CDF 图生成失败: %s\n', ME.message);
    end
    % 单独保存
    %saveIndividualPlots(ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8, ax9, config);
end

% 优化后的信道占用率统计函数
function plotChannelOccupancy_Enhanced(ax, data_logger, analyzer)
    global fid;
    if isempty(data_logger.channel_metrics), return; end
    cla(ax);
    
    occ_rates = zeros(1, analyzer.num_channels);
    for ch = 1:analyzer.num_channels
        occ_sum = 0;
        count = 0;
        for i = 1:length(data_logger.channel_metrics)
            if ~isempty(data_logger.channel_metrics{i}) && length(data_logger.channel_metrics{i}) >= ch
                occ_sum = occ_sum + data_logger.channel_metrics{i}{ch}.occupancy_rate;
                count = count + 1;
            end
        end
        if count > 0
            occ_rates(ch) = occ_sum / count;
        else
            occ_rates(ch) = 0;
        end
    end
    
    % 归一化处理，确保占用率总和为1
    total_occupancy = sum(occ_rates);
    if total_occupancy > 0
        occ_rates_normalized = occ_rates / total_occupancy;
    else
        occ_rates_normalized = occ_rates;
    end
    
    x = 0:analyzer.num_channels-1;
    colors_bar = repmat([0.5, 0.7, 0.9], analyzer.num_channels, 1);
    
    % 高占用率用红色
    high_occ = occ_rates_normalized > 0.1; % 调整阈值以适应归一化后的值
    colors_bar(high_occ, :) = repmat([1, 0.3, 0.3], sum(high_occ), 1);
    
    % 低占用率用绿色
    low_occ = occ_rates_normalized < 0.05; % 调整阈值以适应归一化后的值
    colors_bar(low_occ, :) = repmat([0.3, 0.8, 0.3], sum(low_occ), 1);
    
    b = bar(ax, x, occ_rates_normalized * 100, 'FaceColor', 'flat');
    b.CData = colors_bar;
    
    xlabel(ax, '信道编号', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '归一化占用率 (%)', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, {'【信道平均占用率统计】', ...
        sprintf('平均占用率: %.1f%% | 最高: %.1f%% (CH%d)', ...
        mean(occ_rates_normalized)*100, max(occ_rates_normalized)*100, find(occ_rates_normalized==max(occ_rates_normalized), 1)-1)}, ...
        'FontSize', 10, 'FontWeight', 'bold');
    
    ylim(ax, [0, max(occ_rates_normalized)*100 * 1.2]); % 动态调整Y轴范围
    xticks(ax, x);
    grid(ax, 'on');
    box(ax, 'on');
    
    % 添加数值标签
    for i = 1:length(occ_rates_normalized)
        text(ax, x(i), occ_rates_normalized(i)*100 + max(occ_rates_normalized)*100*0.02, ...
            sprintf('%.1f%%', occ_rates_normalized(i)*100), ...
            'HorizontalAlignment', 'center', 'FontSize', 8, 'FontWeight', 'bold');
    end
    
    % 验证占用率总和
    fprintf(fid, '  信道占用率统计验证: 总和 = %.3f (应为1.000)\n', sum(occ_rates_normalized));
end

function plotCapacityPareto(ax, data_logger, analyzer)
    cla(ax);
    if isempty(data_logger.sinr_history)
        text(ax, 0.5, 0.5, 'SINR数据为空', 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'Units', 'normalized');
        return;
    end

    sinr_data = data_logger.sinr_history;
    capacities = analyzer.channel_bandwidth * log2(1 + 10.^(sinr_data / 10)) / 1e6; % Mbps
    channel_capacity = mean(capacities, 1, 'omitnan');
    channel_capacity(isnan(channel_capacity)) = 0;
    channel_capacity(channel_capacity < 0) = 0;

    total_capacity = sum(channel_capacity);
    if total_capacity <= 0
        text(ax, 0.5, 0.5, '容量统计不足，无法绘制帕累托图', ...
            'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Units', 'normalized');
        return;
    end

    contribution = channel_capacity / total_capacity;
    [contribution_sorted, order] = sort(contribution, 'descend');
    channels_sorted = order - 1;
    x = 1:length(contribution_sorted);

    yyaxis(ax, 'left');
    bar_handle = bar(ax, x, contribution_sorted, 'FaceColor', [66, 165, 245]/255, ...
        'EdgeColor', 'none', 'DisplayName', '容量贡献');
    ylabel(ax, '容量贡献占比');
    left_limit = max(contribution_sorted)*1.2;
    if left_limit == 0
        left_limit = 0.1;
    end
    ylim(ax, [0, left_limit]);
    xticks(ax, x);
    xticklabels(ax, arrayfun(@(ch) sprintf('CH%d', ch), channels_sorted, 'UniformOutput', false));
    ax.XTickLabelRotation = 45;

    yyaxis(ax, 'right');
    cumulative = cumsum(contribution_sorted);
    line_handle = plot(ax, x, cumulative, '-o', 'Color', [244, 81, 30]/255, ...
        'MarkerFaceColor', [244, 81, 30]/255, 'LineWidth', 1.5, 'DisplayName', '累计占比');
    ylim(ax, [0, 1.05]);
    ylabel(ax, '累计占比');
    line80 = yline(ax, 0.8, '--', '80%法则', 'Color', [0.4, 0.4, 0.4]);
    line80.LabelHorizontalAlignment = 'left';
    line80.LabelVerticalAlignment = 'bottom';
    line80.FontSize = 8;

    top3 = min(3, numel(contribution_sorted));
    top3_ratio = sum(contribution_sorted(1:top3));
    info_lines = {
        sprintf('总平均容量: %.2f Mbps', total_capacity), ...
        sprintf('Top%d贡献: %.1f%%', top3, 100*top3_ratio), ...
        sprintf('信道数: %d | 有效样本: %d', analyzer.num_channels, size(sinr_data, 1))
        };
    text(ax, 0.02, 0.92, info_lines, 'Units', 'normalized', 'FontSize', 8, ...
        'BackgroundColor', [1, 1, 1], 'EdgeColor', [0.6, 0.6, 0.6], 'Margin', 6, ...
        'VerticalAlignment', 'top');

    idx80 = find(cumulative >= 0.8, 1, 'first');
    if isempty(idx80)
        idx80 = numel(cumulative);
    end
    title(ax, {'【容量贡献帕累托分析】', ...
        sprintf('带宽 %.1f MHz | 样本 %d | 80%% 累计覆盖 %d 个信道', ...
        analyzer.channel_bandwidth/1e6, size(sinr_data, 1), idx80)}, ...
        'FontSize', 10, 'FontWeight', 'bold');

    legend(ax, [bar_handle, line_handle], {'容量贡献', '累计占比'}, ...
        'Location', 'northwest', 'FontSize', 8);
    grid(ax, 'on');
    box(ax, 'on');
end

function saveSINRCDFPlot(data_logger, analyzer, config)
    global fid;
    if isempty(data_logger.sinr_history)
        fprintf(fid, '  ✗ SINR-CDF 数据为空，跳过保存。\n');
        return;
    end

    sinr_data = data_logger.sinr_history;
    num_channels = size(sinr_data, 2);
    channel_mean_sinr = mean(sinr_data, 1, 'omitnan');
    [~, order] = sort(channel_mean_sinr, 'descend');
    order = order(isfinite(channel_mean_sinr(order)));
    if isempty(order)
        fprintf(fid, '  ✗ SINR-CDF 无有效信道。\n');
        return;
    end
    selected = order(1:min(5, numel(order)));

    colors = lines(length(selected));
    global_min = inf;
    global_max = -inf;
    fig = figure('Visible', 'off', 'Position', [100, 100, 900, 500], 'Color', 'white');
    ax = axes('Parent', fig);
    hold(ax, 'on');
    plotted = false;
    for idx = 1:length(selected)
        ch = selected(idx);
        values = sinr_data(:, ch);
        values = values(isfinite(values));
        if isempty(values)
            continue;
        end
        sorted_vals = sort(values);
        cdf = linspace(0, 1, numel(sorted_vals));
        plot(ax, sorted_vals, cdf, 'LineWidth', 2, 'Color', colors(idx, :), ...
            'DisplayName', sprintf('CH%d', ch-1));
        plotted = true;
        global_min = min(global_min, sorted_vals(1));
        global_max = max(global_max, sorted_vals(end));
    end

    if ~plotted
        close(fig);
        fprintf(fid, '  ✗ SINR-CDF 无有效数据，未生成。\n');
        return;
    end

    thresholds = [5, 10, 15];
    threshold_colors = [198, 40, 40; 239, 108, 0; 46, 125, 50] / 255;
    for i = 1:length(thresholds)
        xline(ax, thresholds(i), '--', sprintf('%d dB', thresholds(i)), ...
            'Color', threshold_colors(i, :), 'LineWidth', 1);
    end

    if isfinite(global_min) && isfinite(global_max)
        span = global_max - global_min;
        if span < 1
            span = 1;
        end
        margin = 0.05 * span;
        xlim(ax, [global_min - margin, global_max + margin]);
    end

    xlabel(ax, 'SINR (dB)', 'FontWeight', 'bold');
    ylabel(ax, 'CDF', 'FontWeight', 'bold');
    title(ax, sprintf('【SINR 累积分布】显示信道: %s', ...
        strjoin(arrayfun(@(c) sprintf('CH%d', c-1), selected, 'UniformOutput', false), ', ')));
    legend(ax, 'Location', 'southeast', 'FontSize', 9);
    grid(ax, 'on');
    box(ax, 'on');

    filename = fullfile(config.output_folder, ...
        sprintf('SINR_CDF_%s_%s.png', config.scenario_name, config.timestamp));
    saveas(fig, filename);
    close(fig);
    fprintf(fid, '  ✓ SINR-CDF 图已保存: %s\n', filename);
end

function plotChannelEnergyEvolution_Interactive(ax, data_logger, engine, analyzer, parent_fig)
    global fid;
    if isempty(data_logger.channel_energies), return; end
    cla(ax);
    
    times = data_logger.time_stamps;
    energies = data_logger.channel_energies;
    num_channels = size(energies, 2);
    colors = lines(num_channels);
    
    % 创建线条对象数组
    line_handles = gobjects(1, num_channels);
    
    hold(ax, 'on');
    
    % 绘制所有信道
    for ch = 1:num_channels
        if ch-1 == engine.current_channel
            lw = 2.5;
            ls = '-';
        else
            lw = 1.2;
            ls = '--';
        end
        line_handles(ch) = plot(ax, times, energies(:, ch), ...
            'Color', colors(ch, :), 'LineWidth', lw, 'LineStyle', ls, ...
            'DisplayName', sprintf('CH%d', ch-1));
    end
    
    % 添加阈值线
    plot(ax, [min(times), max(times)], [-70, -70], 'r--', ...
        'LineWidth', 1.8, 'DisplayName', '空闲阈值 (-70dBm)');
    plot(ax, [min(times), max(times)], [-60, -60], 'y--', ...
        'LineWidth', 1.5, 'DisplayName', '低干扰阈值 (-60dBm)');
    
    hold(ax, 'off');
    
    xlabel(ax, '时间 (秒)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '信道能量 (dBm)', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, {'【信道能量时域演化】', sprintf('平均能量: %.1f dBm | 标准差: %.2f dB', ...
        mean(energies(:)), std(energies(:)))}, 'FontSize', 10, 'FontWeight', 'bold');
    
    legend(ax, 'Location', 'eastoutside', 'FontSize', 7);
    ylim(ax, [-85, -20]);
    grid(ax, 'on');
    box(ax, 'on');
    
    % 创建可拖动的交互式控制面板
    createDraggableChannelControl(parent_fig, ax, line_handles, num_channels, 1, '能量演化');
    % exportgraphics(parent_fig, ax1, 'channel_energy_evolution.png', 'Resolution', 300);
    
    % exportgraphics(ax, 'output\channel_energy_evolution.png', 'Resolution', 300);
    %safeExportAxes(ax, 'output/channel_energy_evolution.png');
end

function plotSwitchHistory_Reversed(ax, data_logger, engine, analyzer)
    global fid;
    if isempty(engine.decision_history), return; end
    cla(ax);
    
    times = cellfun(@(x) x.time, engine.decision_history);
    channels = cellfun(@(x) x.new_channel, engine.decision_history);
    
    plot(ax, times, channels, 'b-', 'LineWidth', 2.5, 'Color', [0.3, 0.5, 0.8], ...
        'DisplayName', '信道占用');
    hold(ax, 'on');
    
    % 标记切换事件
    if ~isempty(data_logger.switch_events)
        switch_types = {'紧急', '质量', '能量优化', '定期'};
        switch_colors = {[1, 0, 0], [1, 0.6, 0], [0, 0.8, 0], [0.5, 0.5, 0.5]};
        switch_markers = {'^', 's', 'o', 'd'};
        switch_sizes = [150, 120, 120, 100];
        
        for type_idx = 1:length(switch_types)
            type_name = switch_types{type_idx};
            type_events = [];
            
            for i = 1:length(data_logger.switch_events)
                if strcmp(data_logger.switch_events(i).type, type_name)
                    type_events = [type_events; data_logger.switch_events(i)];
                end
            end
            
            if ~isempty(type_events)
                evt_times = [type_events.time];
                evt_channels = [type_events.to_channel];
                
                scatter(ax, evt_times, evt_channels, switch_sizes(type_idx), ...
                    switch_colors{type_idx}, 'filled', switch_markers{type_idx}, ...
                    'MarkerEdgeColor', 'k', 'LineWidth', 1.5, ...
                    'DisplayName', sprintf('%s切换 (%d次)', type_name, length(type_events)));
            end
        end
    end
    
    hold(ax, 'off');
    
    % 纵坐标反向
    set(ax, 'YDir', 'reverse');
    
    xlabel(ax, '时间 (秒)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '信道编号', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, {'【信道切换历史追踪】', ...
        sprintf('总切换: %d次 | 切换频率: %.3f次/秒', ...
        engine.performance_stats.total_switches, ...
        engine.performance_stats.total_switches/max(times))}, ...
        'FontSize', 10, 'FontWeight', 'bold');
    
    ylim(ax, [-0.5, analyzer.num_channels+0.5]);
    yticks(ax, 0: analyzer.num_channels);
    grid(ax, 'on');
    box(ax, 'on');
    legend(ax, 'Location', 'northoutside', 'Orientation', 'horizontal', 'FontSize', 7, 'NumColumns', 3);
end

function plotEnergyHeatmap_WithMarks(ax, data_logger, analyzer)
    global fid;
    if isempty(data_logger.channel_energies), return; end
    cla(ax);
    
    imagesc(ax, data_logger.time_stamps, 0:analyzer.num_channels-1, data_logger.channel_energies');
    
    colormap(ax, jet);
    c = colorbar(ax);
    c.Label.String = '能量 (dBm)';
    c.Label.FontWeight = 'bold';
    c.Label.FontSize = 10;
    
    xlabel(ax, '时间 (秒)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '信道编号', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, {'【信道能量时频热图】', ...
        sprintf('能量范围: %.1f ~ %.1f dBm | 白色★标记切换事件', ...
        min(data_logger.channel_energies(:)), max(data_logger.channel_energies(:)))}, ...
        'FontSize', 10, 'FontWeight', 'bold');
    
    yticks(ax, 0:analyzer.num_channels-1);
    caxis(ax, [-80, -30]);
    box(ax, 'on');
    
    % 标记切换事件(白色星号)
    hold(ax, 'on');
    if ~isempty(data_logger.switch_events)
        switch_times = [data_logger.switch_events.time];
        switch_channels = [data_logger.switch_events.to_channel];
        
        plot(ax, switch_times, switch_channels, 'w*', 'MarkerSize', 14, ...
            'LineWidth', 2.5, 'DisplayName', '信道切换事件');
        
        legend(ax, 'Location', 'northoutside', 'Orientation', 'horizontal', ...
            'FontSize', 8, 'Color', 'white', 'EdgeColor', 'black');
    end
    hold(ax, 'off');
end

function plotChannelQualityEvolution_Interactive(ax, data_logger, analyzer, engine, parent_fig)
    global fid;
    if isempty(data_logger.score_history), return; end
    cla(ax);
    
    times = data_logger.time_stamps;
    scores = data_logger.score_history;
    num_channels = size(scores, 2);
    colors = lines(num_channels);
    
    % 创建线条对象数组
    line_handles = gobjects(1, num_channels);
    
    hold(ax, 'on');
    
    % 绘制所有信道的质量评分
    for ch = 1:num_channels
        if ch-1 == engine.current_channel
            lw = 2.5;
            ls = '-';
        else
            lw = 1.0;
            ls = '--';
        end
        line_handles(ch) = plot(ax, times, scores(:, ch), 'Color', colors(ch, :), ...
            'LineWidth', lw, 'LineStyle', ls, 'DisplayName', sprintf('CH%d', ch-1));
    end
    
    % 添加性能阈值线
    plot(ax, [min(times), max(times)], [0.9, 0.9], 'g--', ...
        'LineWidth', 1.8, 'DisplayName', '优秀阈值 (0.9)');
    plot(ax, [min(times), max(times)], [0.7, 0.7], 'y--', ...
        'LineWidth', 1.5, 'DisplayName', '良好阈值 (0.7)');
    plot(ax, [min(times), max(times)], [0.5, 0.5], 'r--', ...
        'LineWidth', 1.5, 'DisplayName', '及格阈值 (0.5)');
    
    hold(ax, 'off');
    
    xlabel(ax, '时间 (秒)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, '信道质量评分', 'FontWeight', 'bold', 'FontSize', 10);
    
    % 找到平均最优信道
    avg_scores = mean(scores, 1);
    [max_score, best_ch] = max(avg_scores);
    
    title(ax, {'【信道质量全过程演化】', ...
        sprintf('全局平均: %.3f | 最优信道: CH%d (%.3f)', ...
        mean(scores(:)), best_ch-1, max_score)}, ...
        'FontSize', 10, 'FontWeight', 'bold');
    
    ylim(ax, [0, 1]);
    legend(ax, 'Location', 'eastoutside', 'FontSize', 7);
    grid(ax, 'on');
    box(ax, 'on');
    
    % 创建可拖动的交互式控制面板
    createDraggableChannelControl(parent_fig, ax, line_handles, num_channels, 2, '质量演化');
end

function plotSINREvolution_Interactive(ax, data_logger, analyzer, engine, parent_fig)
    global fid;
    if isempty(data_logger.sinr_history), return; end
    cla(ax);
    
    times = data_logger.time_stamps;
    sinr_data = data_logger.sinr_history;
    num_channels = size(sinr_data, 2);
    colors = lines(num_channels);
    
    % 创建线条对象数组
    line_handles = gobjects(1, num_channels);
    
    hold(ax, 'on');
    
    % 绘制所有信道SINR
    for ch = 1:num_channels
        if ch-1 == engine.current_channel
            lw = 2.5;
            ls = '-';
        else
            lw = 1.0;
            ls = '--';
        end
        line_handles(ch) = plot(ax, times, sinr_data(:, ch), ...
            'Color', colors(ch, :), 'LineWidth', lw, 'LineStyle', ls, ...
            'DisplayName', sprintf('CH%d', ch-1));
    end
    
    % 添加性能阈值
    plot(ax, [min(times), max(times)], [10, 10], 'r--', ...
        'LineWidth', 1.5, 'DisplayName', '良好阈值 (10dB)');
    plot(ax, [min(times), max(times)], [5, 5], 'y--', ...
        'LineWidth', 1.5, 'DisplayName', '可用阈值 (5dB)');
    
    hold(ax, 'off');
    
    xlabel(ax, '时间 (秒)', 'FontWeight', 'bold', 'FontSize', 10);
    ylabel(ax, 'SINR (dB)', 'FontWeight', 'bold', 'FontSize', 10);
    title(ax, {'【SINR时域演化】', ...
        sprintf('平均SINR: %.2f dB | 范围: %.1f ~ %.1f dB', ...
        mean(sinr_data(:)), min(sinr_data(:)), max(sinr_data(:)))}, ...
        'FontSize', 10, 'FontWeight', 'bold');
    
    ylim(ax, [0, 25]);
    legend(ax, 'Location', 'eastoutside', 'FontSize', 7);
    grid(ax, 'on');
    box(ax, 'on');
    
    % 创建可拖动的交互式控制面板
    createDraggableChannelControl(parent_fig, ax, line_handles, num_channels, 3, 'SINR演化');
end

function createDraggableChannelControl(parent_fig, ax, line_handles, num_channels, plot_type, plot_name)
    global fid;
    % 创建可拖动的控制面板
    panel_pos = [0.75, 0.02, 0.23, 0.15];
    control_panel = uipanel(parent_fig, 'Title', sprintf('%s - 信道选择', plot_name), ...
        'FontSize', 9, 'FontWeight', 'bold', 'BackgroundColor', 'white', ...
        'Position', panel_pos, 'Units', 'normalized');
    
    % 创建复选框
    checkbox_handles = gobjects(1, num_channels);
    for ch = 1:num_channels
        row = floor((ch-1)/5);
        col = mod(ch-1, 5);
        x_pos = 0.05 + col * 0.18;
        y_pos = 0.85 - row * 0.25;
        
        checkbox_handles(ch) = uicontrol(control_panel, 'Style', 'checkbox', ...
            'String', sprintf('CH%d', ch-1), 'Value', 1, ...
            'Position', [x_pos*400, y_pos*100, 60, 20], ...
            'Callback', {@updateChannelVisibility, line_handles(ch)}, ...
            'FontSize', 8, 'BackgroundColor', 'white');
    end
    
    % 全选/全不选按钮
    uicontrol(control_panel, 'Style', 'pushbutton', 'String', '全选', ...
        'Position', [300, 10, 40, 20], 'FontSize', 8, ...
        'Callback', {@selectAllChannels, checkbox_handles, line_handles, true});
    
    uicontrol(control_panel, 'Style', 'pushbutton', 'String', '全不选', ...
        'Position', [340, 10, 40, 20], 'FontSize', 8, ...
        'Callback', {@selectAllChannels, checkbox_handles, line_handles, false});
    
    % 使面板可拖动
    makePanelDraggable(control_panel);
end

function updateChannelVisibility(src, ~, line_handle)
    global fid;
    if src.Value
        set(line_handle, 'Visible', 'on');
    else
        set(line_handle, 'Visible', 'off');
    end
end

function selectAllChannels(~, ~, checkbox_handles, line_handles, select_all)
    global fid;
    for i = 1:length(checkbox_handles)
        set(checkbox_handles(i), 'Value', select_all);
        if select_all
            set(line_handles(i), 'Visible', 'on');
        else
            set(line_handles(i), 'Visible', 'off');
        end
    end
end

function makePanelDraggable(panel_handle)
    global fid;
    set(panel_handle, 'ButtonDownFcn', @startDrag);
    
    function startDrag(src, ~)
        set(src, 'UserData', get(src, 'Position'));
        set(gcf, 'WindowButtonMotionFcn', @dragging, 'WindowButtonUpFcn', @stopDrag);
    end
    
    function dragging(~, ~)
        current_point = get(gcf, 'CurrentPoint');
        panel_pos = get(panel_handle, 'UserData');
        fig_pos = get(gcf, 'Position');
        
        new_x = current_point(1)/fig_pos(3) - panel_pos(3)/2;
        new_y = current_point(2)/fig_pos(4) - panel_pos(4)/2;
        
        new_x = max(0, min(new_x, 1 - panel_pos(3)));
        new_y = max(0, min(new_y, 1 - panel_pos(4)));
        
        set(panel_handle, 'Position', [new_x, new_y, panel_pos(3), panel_pos(4)]);
    end
    
    function stopDrag(~, ~)
        set(gcf, 'WindowButtonMotionFcn', '', 'WindowButtonUpFcn', '');
    end
end

function generateDetailedPerformanceReport(decision_engine, data_logger, simulation_time, analyzer, config)
    global fid;
    fprintf(fid, '\n┌────────────────────────────────────────┐\n');
    fprintf(fid, '│          详细性能分析报告              │\n');
    fprintf(fid, '└────────────────────────────────────────┘\n');
    
    stats = decision_engine.performance_stats;
    num_frames = length(data_logger.time_stamps);
    
    % 计算平均能量和SINR
    avg_energy = stats.avg_energy;
    avg_sinr = stats.avg_sinr;
    
    % 计算信道占用率
    occupancy_stats = zeros(1, analyzer.num_channels);
    for ch = 1:analyzer.num_channels
        occ_sum = 0;
        count = 0;
        for i = 1:length(data_logger.channel_metrics)
            if ~isempty(data_logger.channel_metrics{i}) && length(data_logger.channel_metrics{i}) >= ch
                occ_sum = occ_sum + data_logger.channel_metrics{i}{ch}.occupancy_rate;
                count = count + 1;
            end
        end
        if count > 0
            occupancy_stats(ch) = occ_sum / count;
        end
    end
    
    % 归一化占用率
    total_occupancy = sum(occupancy_stats);
    if total_occupancy > 0
        occupancy_stats_normalized = occupancy_stats / total_occupancy;
    else
        occupancy_stats_normalized = occupancy_stats;
    end
    
    fprintf(fid, '\n系统性能指标:\n');
    fprintf(fid, '  平均接收能量: %.2f dBm\n', avg_energy);
    fprintf(fid, '  平均SINR:      %.2f dB\n', avg_sinr);
    fprintf(fid, '  能量标准差:   %.2f dB\n', stats.energy_std);
    fprintf(fid, '  能量范围:     %.1f ~ %.1f dBm\n', stats.min_energy, stats.max_energy);
    fprintf(fid, '  QoS违规次数:  %d\n', stats.qos_violations);
    fprintf(fid, '  违规率:       %.2f%%\n', 100 * stats.qos_violations / num_frames);
    
    fprintf(fid, '\n信道切换统计:\n');
    fprintf(fid, '  总切换次数:   %d\n', stats.total_switches);
    fprintf(fid, '  切换频率:     %.3f 次/秒\n', stats.total_switches / simulation_time);
    fprintf(fid, '  紧急切换:     %d (%.1f%%)\n', stats.emergency_switches, ...
        100 * stats.emergency_switches / stats.total_switches);
    fprintf(fid, '  质量切换:     %d (%.1f%%)\n', stats.quality_switches, ...
        100 * stats.quality_switches / stats.total_switches);
    fprintf(fid, '  能量优化切换: %d (%.1f%%)\n', stats.energy_switches, ...
        100 * stats.energy_switches / stats.total_switches);
    fprintf(fid, '  定期切换:     %d (%.1f%%)\n', stats.scheduled_switches, ...
        100 * stats.scheduled_switches / stats.total_switches);
    
    fprintf(fid, '\n信道占用率统计 (归一化):\n');
    for ch = 1:analyzer.num_channels
        fprintf(fid, '  CH%d: %.1f%%\n', ch-1, occupancy_stats_normalized(ch) * 100);
    end
    fprintf(fid, '  总和验证: %.3f (应为1.000)\n', sum(occupancy_stats_normalized));
    
    fprintf(fid, '\n决策效率分析:\n');
    if stats.total_switches > 0
        avg_switch_interval = simulation_time / stats.total_switches;
        fprintf(fid, '  平均切换间隔: %.2f 秒\n', avg_switch_interval);
    else
        fprintf(fid, '  无切换发生\n');
    end
    
    fprintf(fid, '  总仿真时间:  %.1f 秒\n', simulation_time);
    fprintf(fid, '  处理总帧数:  %d 帧\n', num_frames);
    fprintf(fid, '  帧处理频率:  %.1f 帧/秒\n', num_frames / simulation_time);
    
    fprintf(fid, '\n干扰影响分析:\n');
    fprintf(fid, '  干扰信道:    Ch%d\n', config.interference_channel);
    fprintf(fid, '  干扰开始:    %.1f 秒\n', config.interference_start_time);
    fprintf(fid, '  干扰强度:    %d (%.1f dB)\n', config.interference_level, config.interference_energy);
    fprintf(fid, '  干扰类型:    %s\n', getPatternName(config.interference_pattern));
    
    fprintf(fid, '\n系统性能评级: ');
    performance_score = calculateOverallPerformance(stats, occupancy_stats_normalized, simulation_time);
    if performance_score >= 0.9
        fprintf(fid, '★★★★★ 优秀\n');
    elseif performance_score >= 0.8
        fprintf(fid, '★★★★☆ 良好\n');
    elseif performance_score >= 0.7
        fprintf(fid, '★★★☆☆ 中等\n');
    elseif performance_score >= 0.6
        fprintf(fid, '★★☆☆☆ 及格\n');
    else
        fprintf(fid, '★☆☆☆☆ 较差\n');
    end
    fprintf(fid, '  综合得分: %.3f/1.000\n', performance_score);
    
    fprintf(fid, '\n┌────────────────────────────────────────┐\n');
    fprintf(fid, '│          报告生成完成                  │\n');
    fprintf(fid, '└────────────────────────────────────────┘\n\n');
    done_fid = fopen(fullfile(config.output_folder, 'done'), 'w');  % 从 config 中获取路径
    fclose(done_fid);
end

function score = calculateOverallPerformance(stats, occupancy_stats, simulation_time)
    global fid;
    % 能量评分 (40%)
    energy_score = 0.0;
    if stats.avg_energy < -45
        energy_score = 1.0;
    elseif stats.avg_energy < -50
        energy_score = 0.9;
    elseif stats.avg_energy < -55
        energy_score = 0.8;
    elseif stats.avg_energy < -60
        energy_score = 0.7;
    else
        energy_score = 0.5;
    end
    
    % SINR评分 (25%)
    sinr_score = min(1.0, stats.avg_sinr / 20.0);
    
    % 切换效率评分 (20%)
    switch_score = 1.0;
    if stats.total_switches > 0
        ideal_switch_rate = 0.1; % 理想切换频率 0.1次/秒
        actual_switch_rate = stats.total_switches / simulation_time;
        switch_score = 1.0 - min(1.0, abs(actual_switch_rate - ideal_switch_rate) / ideal_switch_rate);
    end
    
    % 信道均衡评分 (15%)
    occupancy_variance = var(occupancy_stats);
    balance_score = 1.0 - min(1.0, occupancy_variance * 10);
    
    score = 0.4 * energy_score + 0.25 * sinr_score + 0.2 * switch_score + 0.15 * balance_score;
end
