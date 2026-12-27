function step07_gui(testMode)
% 按 F5 启动。独立于 Step02 的缓存，切换音源不会覆盖之前的实验。
if nargin==0, testMode=false; end
base = fullfile(fileparts(mfilename('fullpath')),'audio');
files = {fullfile(base,'music.wav'),fullfile(base,'aishell-BAC009S0724W0121.wav')};
player = []; data = [];
win = uifigure('Name','数字音频滤波与去噪实验','Position',[50 50 1100 680],...
    'Visible','off','CloseRequestFcn',@finish);
movegui(win,'center')
layout = uigridlayout(win,[6 1],'RowHeight',{40,38,34,'1x',42,26});
top = uigridlayout(layout,[1 8],'ColumnWidth',{'1x',94,165,68,80,65,90,98},'Padding',[0 2 0 2]);
src = uidropdown(top,'Items',{'钢琴音乐','普通话'},'ValueChangedFcn',@refresh);
uibutton(top,'Text','导入 WAV','ButtonPushedFcn',@pick);
noise = uidropdown(top,'Items',{'高斯白噪声','单频干扰'},'ValueChangedFcn',@refresh);
uilabel(top,'Text','SNR (dB)');
level = uispinner(top,'Limits',[-20 100],'Value',10,'Step',5,'ValueChangedFcn',@refresh);
uilabel(top,'Text','单频 (Hz)');
tone = uieditfield(top,'numeric','Value',2000,'Enable','off','ValueChangedFcn',@refresh);
uibutton(top,'Text','重新计算','ButtonPushedFcn',@refresh);
settings = uigridlayout(layout,[1 5],'ColumnWidth',{55,215,94,90,'1x'},'Padding',[0 2 0 2]);
uilabel(settings,'Text','滤波器');
options={'FIR / IIR 对比（自动）','巴特沃斯低通滤波器','FIR 数字低通滤波器','卡尔曼滤波','高频噪声滤波器','低频噪声滤波器'};
method=uidropdown(settings,'Items',options,'ValueChangedFcn',@switchMethod);
uilabel(settings,'Text','截止频率 (Hz)');
cut=uieditfield(settings,'numeric','Value',4000,'Enable','off','ValueChangedFcn',@refresh);
hint=uilabel(settings,'Text','');
metrics = uigridlayout(layout,[1 3],'Padding',[0 0 0 0]);
for k=1:3
    cards(k) = uilabel(metrics,'FontSize',14,'FontWeight','bold','HorizontalAlignment','center');
end
plots = uigridlayout(layout,[2 2],'Padding',[0 0 0 0]);
for k=1:4, ax(k)=uiaxes(plots); end
buttons = uigridlayout(layout,[1 7],'Padding',[0 0 0 0]);
names = {'原声','加噪','FIR','IIR'};
for k=1:4
    plays(k)=uibutton(buttons,'Text',['试听 ' names{k}],'ButtonPushedFcn',@(~,~) listen(k));
end
uibutton(buttons,'Text','停止','ButtonPushedFcn',@halt);
exports(1)=uibutton(buttons,'Text','导出 FIR','ButtonPushedFcn',@(~,~) saveWave(3));
exports(2)=uibutton(buttons,'Text','导出 IIR','ButtonPushedFcn',@(~,~) saveWave(4));
status = uilabel(layout,'Text','正在计算…');
if ~testMode, win.Visible='on'; end
refresh();
if testMode
    assert(max(abs(data.snr-[10.012 17.883 17.853]))<.002)
    noise.Value=noise.Items{2}; refresh();
    assert(max(abs(data.snr-[10.013 39.785 23.062]))<.002)
    level.Value=30; refresh(); disp(data.snr)
    src.Value=src.Items{2}; level.Value=10; refresh(); disp(data.snr)
    noise.Value=noise.Items{1}; refresh(); disp(data.snr)
    assert(data.fs==16000);
    for a=2:6
        method.Value=options{a}; switchMethod([],[]);
        assert(size(data.signals,2)==3 && all(isfinite(data.snr)))
        assert(strcmp(plays(4).Visible,'off'))
        disp([a data.snr])
    end
    method.Value=options{1}; switchMethod([],[]);
    assert(size(data.signals,2)==4 && strcmp(plays(4).Visible,'on'))
    delete(win)
end

    function switchMethod(~,~)
        if strcmp(method.Value,options{5}), cut.Value=4000; end
        if strcmp(method.Value,options{6}), cut.Value=100; end
        refresh()
    end
    function pick(~,~)
        [name,folder]=uigetfile('*.wav','选择音频');
        if isequal(name,0), return; end
        files{3}=fullfile(folder,name);
        src.Items={'钢琴音乐','普通话',['导入 · ' name]};
        src.Value=src.Items{3}; refresh()
    end
    function refresh(varargin)
        halt(); data=[];
        isTone=strcmp(noise.Value,noise.Items{2});
        tone.Enable=matlab.lang.OnOffSwitchState(isTone);
        choice=find(strcmp(options,method.Value));
        both=choice==1;
        cut.Enable=matlab.lang.OnOffSwitchState(choice>=5);
        hints={'白噪声用低通，单频干扰用带阻','巴特沃斯 IIR · 通带至 3400 Hz，阻带从 4000 Hz 开始',...
            '凯泽窗 FIR · 通带至 3400 Hz，阻带从 4000 Hz 开始',...
            '标量卡尔曼估计 · 适合白噪声，使用已知加噪功率',...
            '抑制高频噪声 · 四阶巴特沃斯低通','抑制低频噪声 · 四阶巴特沃斯高通'};
        hint.Text=hints{choice};
        plays(4).Visible=matlab.lang.OnOffSwitchState(both);
        exports(2).Visible=plays(4).Visible;
        if both
            names={'原声','加噪','FIR','IIR'};
            plays(3).Text='试听 FIR'; exports(1).Text='导出 FIR';
            buttons.ColumnWidth=repmat({'1x'},1,7);
        else
            names={'原声','加噪',method.Value};
            plays(3).Text='试听滤波后'; exports(1).Text='导出滤波后';
            buttons.ColumnWidth={'1x','1x','1x',0,'1x','1x',0};
        end
        try
            file=files{strcmp(src.Items,src.Value)};
            freq=2000;
            if isTone, freq=tone.Value; end
            algo=method.Value;
            if both, algo='对比'; end
            data=dsp_trial(file,level.Value,freq,isTone,algo,cut.Value);
            cards(1).Text=sprintf('实测输入 SNR   %.2f dB',data.snr(1));
            if both
              for i=1:2
                cards(i+1).Text=sprintf('%s · %d 阶   %.2f dB  (%+.2f)',...
                    names{i+2},data.order(i),data.snr(i+1),data.snr(i+1)-data.snr(1));
              end
            else
                cards(2).Text=sprintf('输出 SNR   %.2f dB',data.snr(2));
                cards(3).Text=sprintf('信噪比改善量   %+.2f dB',diff(data.snr));
            end
            for i=1:4, legend(ax(i),'off'); cla(ax(i),'reset'); end
            plot(ax(1),data.t,data.signals(:,1:2)); grid(ax(1),'on')
            title(ax(1),'加噪前后'); xlabel(ax(1),'时间 (s)'); ylabel(ax(1),'幅值')
            legend(ax(1),names(1:2))
            if choice==4
                count=min(100,numel(data.kGain));
                plot(ax(2),1:count,data.kGain(1:count),'LineWidth',1.5)
                grid(ax(2),'on'); title(ax(2),'卡尔曼增益收敛过程')
                xlabel(ax(2),'采样点'); ylabel(ax(2),'卡尔曼增益')
            else
            plot(ax(2),data.hz,data.response,'LineWidth',1.3)
            xline(ax(2),data.edges,':','HandleVisibility','off')
            if choice<5, yline(ax(2),-60,'--','HandleVisibility','off'); end
            title(ax(2),'滤波器幅频响应'); grid(ax(2),'on'); ylim(ax(2),[-110 5])
            xlabel(ax(2),'频率 (Hz)'); ylabel(ax(2),'增益 (dB)'); legend(ax(2),names(3:end))
            xlim(ax(2),[0 min(8000,data.fs/2)])
            if choice>=5, xlim(ax(2),[0 min(data.fs/2,cut.Value*3)]); end
            end
            plot(ax(3),data.t,data.signals(:,3:end)); grid(ax(3),'on')
            title(ax(3),'补偿延时后的波形'); xlabel(ax(3),'时间 (s)'); ylabel(ax(3),'幅值')
            legend(ax(3),names(3:end))
            plot(ax(4),data.f,data.db(:,2:end)); grid(ax(4),'on')
            title(ax(4),'单边幅度谱'); xlabel(ax(4),'频率 (Hz)'); ylabel(ax(4),'幅度 (dB)')
            legend(ax(4),names(2:end)); ylim(ax(4),[-150 0])
            xlim(ax(4),[0 data.fs/2])
            if isTone && both
                span=[max(0,freq-600) min(data.fs/2,freq+600)];
                xlim(ax(2),span); xlim(ax(4),span)
            end
            details=sprintf('延时补偿 %s 点',mat2str(data.shift));
            if ~isempty(data.order), details=sprintf('阶数 %s   |   %s',mat2str(data.order),details); end
            status.Text=sprintf('%d Hz   |   %.3f 秒   |   %s   |   %s',data.fs,numel(data.t)/data.fs,method.Value,details);
        catch err
            if testMode, rethrow(err); end
            data=[]; status.Text=err.message;
            for i=1:4, cla(ax(i)); end
            for i=1:3, cards(i).Text='—'; end
            uialert(win,err.message,'请检查输入')
        end
    end
    function halt(varargin)
        if ~isempty(player), stop(player); player=[]; end
    end
    function listen(i)
        if isempty(data), return; end
        halt()
        try
            player=audioplayer(data.gain*data.signals(:,i),data.fs);
            play(player)
        catch err
            uialert(win,err.message,'播放失败')
        end
    end
    function saveWave(i)
        if isempty(data), return; end
        [name,folder]=uiputfile('*.wav','导出去噪音频',[names{i} '_filtered.wav']);
        if isequal(name,0), return; end
        audiowrite(fullfile(folder,name),data.gain*data.signals(:,i),data.fs,'BitsPerSample',24)
        status.Text=['已导出 ' fullfile(folder,name)];
    end
    function finish(~,~)
        halt(); delete(win)
    end
end
