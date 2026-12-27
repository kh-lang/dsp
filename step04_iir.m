%% 1. 重新运行 Step03，复用输入、频带边界和 SNR 评价区间
run(fullfile(fileparts(mfilename('fullpath')),'step03_fir.m'));
firOrder = 2*delay;
iirOrder = zeros(1,2);
lag = zeros(1,2);
iirOut = zeros(N,2);
types = {'low','stop'};
titles = noiseLabels + " · " + ["巴特沃斯低通","巴特沃斯带阻"];
figure(5); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(2,1,'TileSpacing','compact');
for j = 1:2
    %% 2. 以奈奎斯特频率归一化，带阻变换会使原型阶数翻倍
    F = edges{j};
    if j==1
        wp = F(1); ws = F(2); viewHz = [0 8000];
    else
        wp = F([1 4]); ws = F([2 3]); viewHz = toneHz+[-600 600];
    end
    [n,Wn] = buttord(wp/(Fs/2),ws/(Fs/2),Rp,As);
    [z,p,g] = butter(n,Wn,types{j});
    assert(all(abs(p)<1),'存在不稳定极点');
    iirOrder(j) = numel(p);
    % 避免高阶多项式的舍入误差，使用二阶节串联
    [sos,gain] = zp2sos(z,p,g);
    sos(1,1:3) = gain*sos(1,1:3);
    iirSections{j} = sos;       % Step05 复用含增益的二阶节

    % 逐节相乘得到总响应，额外检查频带边界和奈奎斯特点
    hz = unique([linspace(0,Fs/2,131073) F])';
    H = ones(size(hz));
    for q = 1:size(sos,1)
        H = H.*freqz(sos(q,1:3),sos(q,4:6),hz,Fs);
    end
    db = 20*log10(max(abs(H),1e-12));
    if j==1
        pass = hz<=wp; stop = hz>=ws;
    else
        pass = hz<=wp(1) | hz>=wp(2); stop = hz>=ws(1) & hz<=ws(2);
    end
    loss = -min(db(pass));
    atten = -max(db(stop));
    fprintf('IIR %d: order %d, pass loss %.5f dB, stop %.5f dB\n',j,iirOrder(j),loss,atten);
    assert(loss<=Rp+1e-6 && atten>=As-1e-6,'幅频响应未达标');
    nexttile
    plot(hz,db); grid on; xlim(viewHz); ylim([-110 5])
    xline(F,':'); yline(-As,'--',sprintf('-%g dB',As))
    title(sprintf('%s（%d 阶）',titles(j),iirOrder(j)))
    xlabel('频率 (Hz)'); ylabel('增益 (dB)')

    % 单向滤波，互相关峰值估计整体延时。不能消除频率相关的相位失真
    pad = max(delay);
    y = sosfilt(sos,[inputs(:,j);zeros(pad,1)]);
    [c,lags] = xcorr(y(1:N),x,pad);
    [~,m] = max(c(lags>=0));
    lag(j) = m-1;
    iirOut(:,j) = y(lag(j)+(1:N));
end

%% 3. 使用 Step03 的原始音频作参考
iirWhite = iirOut(:,1);
iirTone = iirOut(:,2);
snrIIR = snrRef(iirOut);
playGain = 1/max(1,max(abs([x inputs out iirOut]),[],'all'));
disp(table(["白噪声";"单频干扰"],firOrder',iirOrder',lag',snrIn',snrOut',snrIIR',...
    'VariableNames',{'Noise','FIR_order','IIR_order','IIR_lag','Input_dB','FIR_dB','IIR_dB'}))
figure(6); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(2,2,'TileSpacing','compact')
for j = 1:2
    pair = [inputs(:,j) iirOut(:,j)];
    axTime = nexttile;
    plot(t,pair); grid on; axis tight; legend('滤波前','滤波后')
    xlabel('时间 (s)'); ylabel('幅值')
    axTime.TitleHorizontalAlignment = 'left';
    title(titles(j))
    subtitle(sprintf('时域波形 · 输出 SNR %.2f dB',snrIIR(j)))
    amp = abs(fft(pair))/N;
    amp = amp(1:numel(f),:);
    amp(mid,:) = 2*amp(mid,:);
    axFreq = nexttile;
    plot(f,20*log10(max(amp,1e-8))); grid on; ylim([-150 0])
    if j==1, xlim([0 Fs/2]); else, xlim(toneHz+[-600 600]); end
    axFreq.TitleHorizontalAlignment = 'left';
    title(noiseLabels(j) + " · 单边幅度谱"); xlabel('频率 (Hz)'); ylabel('幅度 (dB)')
    legend('滤波前','滤波后')
end
