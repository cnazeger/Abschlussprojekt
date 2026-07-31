function  preprocessing
%% set up paths
switch computer
    case 'GLNXA64'
         datadir='/data/pt_02262/data/temp/krohn_Abschluss/Abschlussprojekt/Daten';
        spm_path='/data/u_krohn_software/my_projects/MATLAB/Toolbox/spm12/';
    case 'MACI64'
        datadir='/Users/cansunazeger/Desktop/Abschlussarbeit/Daten';
        spm_path='/Users/cansunazeger/Documents/MATLAB/spm12/';
end
demographics_raw=fullfile(datadir,'demographics_raw.xlsx');
demographics_proc=fullfile(datadir,'demographics_proc.xlsx');
demo_proc_mat=fullfile(datadir,'demographics_proc.mat');
duplicatevars={'HormonePresent_Baseline','HormonePresent_PreCPT','x0back_HormonePresent_PreStress','x0back_HormonePresent'};

addpath(genpath(spm_path))
%% preallocate tabe
if exist(demographics_proc,'file')==0
    sheets=sheetnames(demographics_raw);
    for a=2:length(sheets)
        if contains(sheets{a},'raw data')
            tmptbl=readtable(demographics_raw,'sheet',sheets{a});
            sheetout=strrep(sheets{a},' ','_');
            sheetout=strrep(sheetout,'-','_');
            rawdata.(sheetout)=tmptbl;
            continue
        end
        if a==2
            data_table=readtable(demographics_raw,'sheet',sheets{a});
            data_table.SubjectID=arrayfun(@(x)num2str(x),data_table.SubjectID,'UniformOutput',false);
            data_table.Properties.RowNames=data_table.SubjectID;

        else
            tmptbl=readtable(demographics_raw,'sheet',sheets{a});
            tmptbl.SubjectID=[];
            varnames=tmptbl.Properties.VariableNames;

            if sum(contains(varnames,duplicatevars))>0
                newvarnames=cellfun(@(x)[sheets{a},'_',x],varnames,'UniformOutput',false);
                newvarnames(cellfun(@length,newvarnames)>63)=cellfun(@(x)x(1:63),...
                    newvarnames(cellfun(@length,newvarnames)>63),'UniformOutput',false);
                tmptbl.Properties.VariableNames=     newvarnames;
            end
            data_table=[data_table,tmptbl];
        end

    end
    writetable(data_table,demographics_proc,'WriteVariableNames',true);
    save(demo_proc_mat,'data_table')
else
    data_table=readtable(demographics_proc);
    data_table.Properties.RowNames=data_table.SubjectID;
end
%% fMRI -übernommen aus dem Kurs!!
% anatomische Bilder koregistrieren und die fMRT-Bilder an das anatomische
% Bild koregistrieren

%% Preprocessing settings
root_dir = '/Users/cansunazeger/Desktop/Abschlussarbeit/Daten/fMRI';

subj_dirs = dir([root_dir '/sub-*']);

voxel_sizes_anat = [1 1 1];
voxel_sizes_func = [3 3 3];

smooth_FWHM = voxel_sizes_func .* 2;

slice_times_sec = [0,1.0325,0.06,1.095,0.12,1.155,0.1825,1.215,0.2425,1.2775,0.3025,1.3375,0.365,1.3975,0.425,1.46,0.485,1.52,0.5475,1.58,0.6075,1.6425,0.6675,1.7025,0.73,1.7625,0.79,1.825,0.85,1.885,0.9125,1.945,0.9725];
slice_times_ms = slice_times_sec .* 1000;

TR = 2;
conditions={'ses-hormoneabsent','ses-hormonepresent'};
%% Preprocessing Loop über alle Probanden
%%% (Tipp: Schritte innerhalb des Loops erstmal einzeln ausprobieren mit nur einem Probanden)
for iSubject = 1:numel(subj_dirs)

    %%% Ordner Pfad des aktuellen Probanden (z.B. sub-01) definieren
    curr_subj = subj_dirs(iSubject);
    curr_subj_dir = [curr_subj.folder filesep curr_subj.name];
    for cond=1:length(conditions)
        %% Structural preprocessing
        curr_cond=conditions{cond};
        %%% 'anat' Ordner Pfad des aktuellen Probanden definieren
        curr_anat_folder = [curr_subj_dir filesep curr_cond filesep 'anat'];

        %%% T1.nii.gz Datei Pfad definieren
        T1_file = dir([curr_anat_folder filesep 'sub*T1w.nii.gz']);

        if numel(T1_file) ~= 1
            error('Error: Not exactly 1 T1.nii.gz archive found!')
        end

        T1_file_path = [T1_file.folder filesep T1_file.name];

        %%% gz Archiv entpacken (mit gunzip)
        gunzip(T1_file_path)

        %%% T1.nii Datei Pfad definieren
        T1_nii = dir([curr_anat_folder filesep 'sub*T1w.nii']);

        if numel(T1_nii) ~= 1
            error('Error: Not exactly 1 T1.nii file found!')
        end

        T1_nii_path = [T1_nii.folder filesep T1_nii.name];

        %% SPM Batch für structural preprocessing
        if isempty(dir(fullfile(T1_nii.folder,'c1*')))
            clear matlabbatch

            % Segment

            %%% Diesen Pfad durch den aktuellen T1.nii Pfad ersetzen (Variable nutzen)
            matlabbatch{1}.spm.spatial.preproc.channel.vols = {T1_nii_path};

            matlabbatch{1}.spm.spatial.preproc.channel.biasreg = 0.001;
            matlabbatch{1}.spm.spatial.preproc.channel.biasfwhm = 60;
            matlabbatch{1}.spm.spatial.preproc.channel.write = [0 1];

            %%% TPM Pfad relativ zu Ihrem SPM-Pfad definieren (am besten mit Variable)
            matlabbatch{1}.spm.spatial.preproc.tissue(1).tpm = {[spm_path filesep 'tpm' filesep 'TPM.nii,1']};
            matlabbatch{1}.spm.spatial.preproc.tissue(1).ngaus = 1;
            matlabbatch{1}.spm.spatial.preproc.tissue(1).native = [1 0];
            matlabbatch{1}.spm.spatial.preproc.tissue(1).warped = [0 0];

            %%% Auch hier Ihren TPM Pfad definieren
            matlabbatch{1}.spm.spatial.preproc.tissue(2).tpm = {[spm_path filesep 'tpm' filesep 'TPM.nii,2']};
            matlabbatch{1}.spm.spatial.preproc.tissue(2).ngaus = 1;
            matlabbatch{1}.spm.spatial.preproc.tissue(2).native = [1 0];
            matlabbatch{1}.spm.spatial.preproc.tissue(2).warped = [0 0];

            %%% Auch hier Ihren TPM Pfad definieren
            matlabbatch{1}.spm.spatial.preproc.tissue(3).tpm = {[spm_path filesep 'tpm' filesep 'TPM.nii,3']};
            matlabbatch{1}.spm.spatial.preproc.tissue(3).ngaus = 2;
            matlabbatch{1}.spm.spatial.preproc.tissue(3).native = [1 0];
            matlabbatch{1}.spm.spatial.preproc.tissue(3).warped = [0 0];

            %%% Auch hier Ihren TPM Pfad definieren
            matlabbatch{1}.spm.spatial.preproc.tissue(4).tpm = {[spm_path filesep 'tpm' filesep 'TPM.nii,4']};
            matlabbatch{1}.spm.spatial.preproc.tissue(4).ngaus = 3;
            matlabbatch{1}.spm.spatial.preproc.tissue(4).native = [1 0];
            matlabbatch{1}.spm.spatial.preproc.tissue(4).warped = [0 0];

            %%% Auch hier Ihren TPM Pfad definieren
            matlabbatch{1}.spm.spatial.preproc.tissue(5).tpm = {[spm_path filesep 'tpm' filesep 'TPM.nii,5']};
            matlabbatch{1}.spm.spatial.preproc.tissue(5).ngaus = 4;
            matlabbatch{1}.spm.spatial.preproc.tissue(5).native = [1 0];
            matlabbatch{1}.spm.spatial.preproc.tissue(5).warped = [0 0];

            %%% Auch hier Ihren TPM Pfad definieren
            matlabbatch{1}.spm.spatial.preproc.tissue(6).tpm = {[spm_path filesep 'tpm' filesep 'TPM.nii,6']};
            matlabbatch{1}.spm.spatial.preproc.tissue(6).ngaus = 2;
            matlabbatch{1}.spm.spatial.preproc.tissue(6).native = [0 0];
            matlabbatch{1}.spm.spatial.preproc.tissue(6).warped = [0 0];

            matlabbatch{1}.spm.spatial.preproc.warp.mrf = 1;
            matlabbatch{1}.spm.spatial.preproc.warp.cleanup = 1;
            matlabbatch{1}.spm.spatial.preproc.warp.reg = [0 0.001 0.5 0.05 0.2];
            matlabbatch{1}.spm.spatial.preproc.warp.affreg = 'mni';
            matlabbatch{1}.spm.spatial.preproc.warp.fwhm = 0;
            matlabbatch{1}.spm.spatial.preproc.warp.samp = 3;
            matlabbatch{1}.spm.spatial.preproc.warp.write = [0 1];
            matlabbatch{1}.spm.spatial.preproc.warp.vox = NaN;
            matlabbatch{1}.spm.spatial.preproc.warp.bb = [NaN NaN NaN
                NaN NaN NaN];

            % Fileparts: get folder
            matlabbatch{2}.cfg_basicio.file_dir.cfg_fileparts.files(1) = cfg_dep('Segment: Bias Corrected (1)', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','channel', '()',{1}, '.','biascorr', '()',{':'}));

            % Image Calculator: create skull-stripped & bias-corrected T1
            matlabbatch{3}.spm.util.imcalc.input(1) = cfg_dep('Segment: Bias Corrected (1)', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','channel', '()',{1}, '.','biascorr', '()',{':'}));
            matlabbatch{3}.spm.util.imcalc.input(2) = cfg_dep('Segment: c1 Images', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','tiss', '()',{1}, '.','c', '()',{':'}));
            matlabbatch{3}.spm.util.imcalc.input(3) = cfg_dep('Segment: c2 Images', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','tiss', '()',{2}, '.','c', '()',{':'}));
            matlabbatch{3}.spm.util.imcalc.input(4) = cfg_dep('Segment: c3 Images', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','tiss', '()',{3}, '.','c', '()',{':'}));
            matlabbatch{3}.spm.util.imcalc.output = 'skullStripped_biasCorrected_T1.nii';
            matlabbatch{3}.spm.util.imcalc.outdir(1) = cfg_dep('Get Pathnames: Directories (unique)', substruct('.','val', '{}',{2}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','up'));
            matlabbatch{3}.spm.util.imcalc.expression = 'i1 .* (i2+i3+i4)';
            matlabbatch{3}.spm.util.imcalc.var = struct('name', {}, 'value', {});
            matlabbatch{3}.spm.util.imcalc.options.dmtx = 0;
            matlabbatch{3}.spm.util.imcalc.options.mask = -1;
            matlabbatch{3}.spm.util.imcalc.options.interp = 0;
            matlabbatch{3}.spm.util.imcalc.options.dtype = 16;

            % Normalise: Write (normalise T1 to MNI Space)
            matlabbatch{4}.spm.spatial.normalise.write.subj.def(1) = cfg_dep('Segment: Forward Deformations', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','fordef', '()',{':'}));
            matlabbatch{4}.spm.spatial.normalise.write.subj.resample(1) = cfg_dep('Segment: Bias Corrected (1)', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','channel', '()',{1}, '.','biascorr', '()',{':'}));
            matlabbatch{4}.spm.spatial.normalise.write.subj.resample(2) = cfg_dep('Image Calculator: ImCalc Computed Image: skullStripped_biasCorrected_T1.nii', substruct('.','val', '{}',{3}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','files'));
            matlabbatch{4}.spm.spatial.normalise.write.woptions.bb = [-78 -112 -70
                78 76 85];
            matlabbatch{4}.spm.spatial.normalise.write.woptions.vox = voxel_sizes_anat; %%% Voxelgrößen des T1-Bildes eingeben
            matlabbatch{4}.spm.spatial.normalise.write.woptions.interp = 7;
            matlabbatch{4}.spm.spatial.normalise.write.woptions.prefix = 'w';

            % Batch starten
            spm_jobman('run',matlabbatch)
        end

        %% Functional Preprocessing

        %%% Für aktuellen Probanden: 'func' Ordner Pfad definieren
        curr_func_folder = [curr_subj_dir filesep curr_cond filesep 'func'];

        %%% Alle BOLD-Runs des aktuellen Probanden holen ('bold.nii.gz')
        func_runs = dir([curr_func_folder filesep '*_sbref.nii.gz']);

        %%% Loop über alle BOLD-Runs
        for iRun = 1:numel(func_runs)

            %%% Im Loop: Pfad des aktuellen BOLD-Runs definieren
            curr_func_run = func_runs(iRun);
            curr_func_run_path = [curr_func_run.folder filesep curr_func_run.name];

            %%% gz-Archiv des aktuellen BOLD-Runs entpacken (mit gunzip)
            gunzip(curr_func_run_path)

            %%% .nii Pfad definieren
            curr_func_nii_path = curr_func_run_path(1:end-3);

            %%% Nifti laden (mit spm_vol)
            func_vols = spm_vol(curr_func_nii_path);

            % Cell-Array der Nifti-Volumen erstellen ('PFAD,1'; 'PFAD,2'; usw.)
            func_cell = cell(numel(func_vols),1);
            for iVol = 1:numel(func_vols)
                func_cell(iVol) = {[curr_func_nii_path ',' num2str(iVol)]};
            end

            %% SPM Batch für functional preprocessing
            clear matlabbatch

            % Realign & Unwarp

            %%% Scans durch unser Cell-Array der Nifti-Volumen ersetzen
            matlabbatch{1}.spm.spatial.realignunwarp.data.scans = func_cell;

            matlabbatch{1}.spm.spatial.realignunwarp.data.pmscan = '';
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.quality = 0.9;
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.sep = 4;
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.fwhm = 5;
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.rtm = 0;
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.einterp = 7;
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.ewrap = [0 0 0];
            matlabbatch{1}.spm.spatial.realignunwarp.eoptions.weight = '';
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.basfcn = [12 12];
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.regorder = 1;
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.lambda = 100000;
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.jm = 0;
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.fot = [4 5];
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.sot = [];
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.uwfwhm = 4;
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.rem = 1;
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.noi = 5;
            matlabbatch{1}.spm.spatial.realignunwarp.uweoptions.expround = 'Average';
            matlabbatch{1}.spm.spatial.realignunwarp.uwroptions.uwwhich = [2 1];
            matlabbatch{1}.spm.spatial.realignunwarp.uwroptions.rinterp = 7;
            matlabbatch{1}.spm.spatial.realignunwarp.uwroptions.wrap = [0 0 0];
            matlabbatch{1}.spm.spatial.realignunwarp.uwroptions.mask = 1;
            matlabbatch{1}.spm.spatial.realignunwarp.uwroptions.prefix = 'u';

            % Slice-Timing
            matlabbatch{2}.spm.temporal.st.scans{1}(1) = cfg_dep('Realign & Unwarp: Unwarped Images (Sess 1)', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','sess', '()',{1}, '.','uwrfiles'));

            matlabbatch{2}.spm.temporal.st.nslices = numel(slice_times_ms); %%% Anzahl der Slices eingeben (mit Variable)
            matlabbatch{2}.spm.temporal.st.tr = TR; %%% TR eingeben (mit Variable)
            matlabbatch{2}.spm.temporal.st.ta = TR-(TR/numel(slice_times_ms)); %%% TA eingeben (mit Variable)

            %%% Slice-Order eingeben (mit Variable)
            matlabbatch{2}.spm.temporal.st.so = slice_times_ms;

            matlabbatch{2}.spm.temporal.st.refslice = (TR*1000)/2; %%% Reference-Slice definieren (mit Variable)

            matlabbatch{2}.spm.temporal.st.prefix = 'a';

            % Coregister: Estimate

            %%% Pfad zu "skull-stripped bias-corrected" T1 Bild definieren
            skullStripped_biasCorr_path = [curr_anat_folder filesep 'skullStripped_biasCorrected_T1.nii'];
            skullStripped_biasCorr = dir(skullStripped_biasCorr_path);

            if numel(skullStripped_biasCorr) ~= 1
                error('Error: Not exactly 1 skull-stripped bias-corrected image found!')
            end

            %%% Pfad ersetzen durch den des skull-stripped bias-corrected Bildes
            matlabbatch{3}.spm.spatial.coreg.estimate.ref = {skullStripped_biasCorr_path};

            matlabbatch{3}.spm.spatial.coreg.estimate.source(1) = cfg_dep('Realign & Unwarp: Unwarped Mean Image', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','meanuwr'));
            matlabbatch{3}.spm.spatial.coreg.estimate.other(1) = cfg_dep('Slice Timing: Slice Timing Corr. Images (Sess 1)', substruct('.','val', '{}',{2}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('()',{1}, '.','files'));
            matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.cost_fun = 'nmi';
            matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.sep = [4 2];
            matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.tol = [0.02 0.02 0.02 0.001 0.001 0.001 0.01 0.01 0.01 0.001 0.001 0.001];
            matlabbatch{3}.spm.spatial.coreg.estimate.eoptions.fwhm = [7 7];

            % Normalise: Write

            %%% Pfad zu 'y_*.nii' Bild definieren (Deformationsmatrix in MNI-Space)
            y_image = dir([curr_anat_folder filesep 'y_*.nii']);

            if numel(y_image) ~= 1
                error('Error: Not exactly 1 y_*.nii image found!')
            end

            y_image_path = [y_image.folder filesep y_image.name];

            %%% Pfad ersetzen durch den des 'y_*.nii' Bildes
            matlabbatch{4}.spm.spatial.normalise.write.subj.def = {y_image_path};

            matlabbatch{4}.spm.spatial.normalise.write.subj.resample(1) = cfg_dep('Coregister: Estimate: Coregistered Images', substruct('.','val', '{}',{3}, '.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','cfiles'));
            matlabbatch{4}.spm.spatial.normalise.write.woptions.bb = [-78 -112 -70
                78 76 85];
            matlabbatch{4}.spm.spatial.normalise.write.woptions.vox = voxel_sizes_func; %%% Voxelgrößen der funktionellen Bilder definieren (mit Variable)
            matlabbatch{4}.spm.spatial.normalise.write.woptions.interp = 7;
            matlabbatch{4}.spm.spatial.normalise.write.woptions.prefix = 'w';

            % Smoothing
            matlabbatch{5}.spm.spatial.smooth.data(1) = cfg_dep('Normalise: Write: Normalised Images (Subj 1)', substruct('.','val', '{}',{4}, '.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('()',{1}, '.','files'));
            matlabbatch{5}.spm.spatial.smooth.fwhm = smooth_FWHM; %%% FWHM des Smoothing-Kernels eingeben (mit Variable)
            matlabbatch{5}.spm.spatial.smooth.dtype = 0;
            matlabbatch{5}.spm.spatial.smooth.im = 0;
            matlabbatch{5}.spm.spatial.smooth.prefix = 's';

            % Batch starten
            spm_jobman('run',matlabbatch)
        end
    end

end




%% demographics
end

