%% 1. 固定滤波器和对齐方式，只改变噪声强度
run(fullfile(fileparts(mfilename('fullpath')),'step04_iir.m'));
targets = (0:45)';   % 整段信号的目标 SNR，单位 dB
baseNoise = inputs-x;
noiseNames = ["白噪声低通","单频带阻"];
batch = cell(2,1);
figure(8); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(2,2,'TileSpacing','compact')
for j = 1:2
    % 与 Step02 使用同一条噪声序列。幅值比对应 20*log10
    scores = zeros(numel(targets),3);
    for r = 1:numel(targets)
        scale = 10^((snrDb-targets(r))/20);
        noisy = x + scale*baseNoise(:,j);
        padded = [noisy; zeros(max(delay),1)];
        yf = fftfilt(firCoeffs{j},padded);
        yi = sosfilt(iirSections{j},padded);
        % FIR 固定群延时，IIR 固定为 Step04 估计的整体延时
        pair = [yf(delay(j)+(1:N)),yi(lag(j)+(1:N))];
        scores(r,:) = snrRef([noisy,pair]);
    end
    improvement = scores(:,2:3)-scores(:,1);
    assert(all(isfinite(scores),'all'),'请检查输入音频及噪声功率');
    base = find(targets==snrDb,1);
    if ~isempty(base)
        assert(max(abs(scores(base,:)-[snrIn(j),snrOut(j),snrIIR(j)]))<1e-5,...
            '基准组与 Step04 不一致');
    end
    batch{j} = table(repmat(noiseNames(j),size(targets)),targets,scores(:,1),...
        scores(:,2),scores(:,3),improvement(:,1),improvement(:,2),...
        'VariableNames',{'Noise','Target_dB','Input_dB','FIR_dB','IIR_dB','FIR_gain_dB','IIR_gain_dB'});
    nexttile
    plot(targets,scores(:,2:3),'LineWidth',1.6); hold on
    plot(targets,scores(:,1),'k:','LineWidth',1.2,'Color',[.55 .55 .55]); hold off
    grid on; title(noiseNames(j)+"：输出信噪比")
    xlabel('设定输入 SNR (dB)'); ylabel('SNR (dB)')
    legend('FIR','IIR','未滤波','Location','northwest')
    nexttile
    plot(targets,improvement,'LineWidth',1.6); grid on
    yline(0,'--','HandleVisibility','off')
    title(noiseNames(j)+"：信噪比改善量")
    xlabel('设定输入 SNR (dB)'); ylabel('输出减输入 (dB)')
    legend('FIR','IIR','Location','best')
    for a = 1:2
        first = find(improvement(:,a)<0,1);
        if ~isempty(first)
            fprintf('Group %d, filter %d: first negative gain at %g dB\n',j,a,targets(first));
        end
    end
end
sweepResults = vertcat(batch{:});
writetable(sweepResults,fullfile(cfg.folder,'step06_results.csv'),'Encoding','UTF-8');
