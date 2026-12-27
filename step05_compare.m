%% 1. 复用同一输入和评价区间，列顺序为 FIR、IIR
run(fullfile(fileparts(mfilename('fullpath')),'step04_iir.m'));
orders = [firOrder(:),iirOrder(:)];
shift = [delay(:),lag(:)];
outputDb = [snrOut(:),snrIIR(:)];
gainDb = outputDb-snrIn(:);
elapsedMs = zeros(2);
musicError = zeros(2);
noiseLeft = zeros(2);
mult = zeros(2);
reference = x(idx);
for j = 1:2
    coeff = firCoeffs{j};
    sections = iirSections{j};
    % 每点乘法预算：普通直接型 FIR，归一化二阶节每节按 5 次计
    % 不利用对称性或零系数。实际 FIR 使用 FFT 分块，另行计时
    mult(j,:) = [numel(coeff),5*size(sections,1)];
    methods = {@(v) fftfilt(coeff,v), @(v) sosfilt(sections,v)};
    filteredPair = [out(:,j),iirOut(:,j)];
    v = inputs(:,j);
    for a = 1:2
        process = methods{a};
        % 相同长度，计时仅含滤波调用，不含设计、补偿、绘图
        elapsedMs(j,a) = 1000*timeit(@() process(v));
        % 利用线性叠加：输出误差 = 原声经滤波产生的变化 + 残余噪声
        clean = process(x);
        aligned = clean(idx+shift(j,a));
        musicError(j,a) = 100*norm(aligned-reference)/norm(reference);
        noiseLeft(j,a) = 100*norm(filteredPair(idx,a)-aligned)/norm(reference);
    end
end

%% 2. 展示并保存本次实验。两项相对误差均以原声 RMS 为分母
result = table(["白噪声";"单频干扰";"白噪声";"单频干扰"], ...
    ["FIR";"FIR";"IIR";"IIR"],orders(:),mult(:),shift(:), ...
    repmat(snrIn(:),2,1),outputDb(:),gainDb(:),elapsedMs(:),musicError(:),noiseLeft(:), ...
    'VariableNames',{'Noise','Filter','Order','NominalMultPerSample','ShiftSamples', ...
    'Input_dB','Output_dB','Gain_dB','Time_ms','CleanChange_pct','ResidualNoise_pct'});
disp(result)
writetable(result,fullfile(cfg.folder,'step05_results.csv'),'Encoding','UTF-8');
figure(7); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(2,2,'TileSpacing','compact')
values = {orders,elapsedMs,gainDb,[musicError(2,:);noiseLeft(2,:)]};
headings = ["滤波器阶数","整段滤波耗时 (ms)","信噪比改善量 (dB)","单频组：相对原声的 RMS (%)"];
for k = 1:4
    nexttile
    bars = bar(values{k}); grid on
    xticks([1 2]); xticklabels({'白噪声低通','单频带阻'})
    if k==4, xticklabels({'原声变化','残余干扰'}); end
    title(headings(k)); legend('FIR','IIR','Location','best')
    fmt = '%.3g';
    if k==1, fmt = '%.0f'; end  % 显示完整阶数，例如 1294
    for a = 1:2
        text(bars(a).XEndPoints,bars(a).YEndPoints,compose(fmt,bars(a).YData), ...
            'HorizontalAlignment','center','VerticalAlignment','bottom')
    end
    lim = ylim; ylim([lim(1) lim(2)+0.18*diff(lim)])
end
