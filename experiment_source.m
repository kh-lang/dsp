function cfg = experiment_source()
% Step01～06 共用音源。切换后保存此文件，再运行 run_steps。
source = "aishell";  % "aishell" 普通话，"music" 钢琴音乐

root = fileparts(mfilename('fullpath'));
switch source
    case "aishell"
        cfg.label = "普通话";
        cfg.file = fullfile(root,'audio','aishell-BAC009S0724W0121.wav');
    case "music"
        cfg.label = "钢琴音乐";
        cfg.file = fullfile(root,'audio','music.wav');
    otherwise
        error('音源请填写 "aishell" 或 "music"。')
end
cfg.folder = fullfile(root,'results',char(source));
cfg.cache = fullfile(cfg.folder,'noisy_data.mat');
end
