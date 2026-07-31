%% Clear the workspace
clear all
close all

%% Add SPM
spm_path = 'F:\Dropbox\Public\fMRI_Datasets\spm25\spm';
addpath(spm_path)
spm fmri

%% Setup
outdir = '/data/pt_01902/Data/fMRI_Course/ds000117_Dropbox/derivatives/second_level/paired_Ttests';

first_level_dir = '/data/pt_01902/Data/fMRI_Course/ds000117_Dropbox/derivatives/first_level';

sub_dirs = dir([first_level_dir '/sub-*']);

% Every row of con_numbers defines one comparison of two contrasts
con_numbers = {'0003' '0010';  % Vergleich 1
               '0005' '0012'}; % Vergleich 2
con_names = {'Sham_VS_Active_for_Words_vs_Pseudowords'; % Comparison 1
             'Sham_VS_Active_for_Complex_vs_Simple'};   % Comparison 2
         
GM_mask_path = ''; % optional: add path of gray matter mask (e.g. gray_matter_mask_bin.nii from Moodle)
         
%% Loop across all paired t-tests
for iCon = 1:size(con_numbers,1)
%%
    clear matlabbatch
    
    curr_con_name = con_names{iCon}
    
    con_num1 = con_numbers{iCon,1};
    con_num2 = con_numbers{iCon,2};
    
    curr_outdir = [outdir '/' curr_con_name];
    mkdir(curr_outdir)

    for iSub = 1:numel(sub_dirs)
        
        curr_sub = sub_dirs(iSub).name;
        curr_folder = [first_level_dir '/' curr_sub];
        
        % get con-images of current subject & store in cell array
        con_images_cell = {};
        con_image1 = dir([curr_folder '/con_' con_num1 '.nii']);
        con_image2 = dir([curr_folder '/con_' con_num2 '.nii']);

        if isempty(con_image1) || isempty(con_image2)
            error(['Error: con-images of ' curr_folder ' not found!'])
        end

        con_images_cell{1} = [con_image1.folder '/' con_image1.name];
        con_images_cell{2} = [con_image2.folder '/' con_image2.name];
        con_images_cell = con_images_cell';

        matlabbatch{1}.spm.stats.factorial_design.des.pt.pair(iSub).scans = con_images_cell;
        
    end

    %% Define the rest of the batch
    matlabbatch{1}.spm.stats.factorial_design.dir = {curr_outdir};
    
    matlabbatch{1}.spm.stats.factorial_design.des.pt.gmsca = 0;
    matlabbatch{1}.spm.stats.factorial_design.des.pt.ancova = 0;
    matlabbatch{1}.spm.stats.factorial_design.cov = struct('c', {}, 'cname', {}, 'iCFI', {}, 'iCC', {});
    matlabbatch{1}.spm.stats.factorial_design.multi_cov = struct('files', {}, 'iCFI', {}, 'iCC', {});
    matlabbatch{1}.spm.stats.factorial_design.masking.tm.tm_none = 1;
    matlabbatch{1}.spm.stats.factorial_design.masking.im = 1;
    matlabbatch{1}.spm.stats.factorial_design.masking.em = {GM_mask_path};
    matlabbatch{1}.spm.stats.factorial_design.globalc.g_omit = 1;
    matlabbatch{1}.spm.stats.factorial_design.globalm.gmsca.gmsca_no = 1;
    matlabbatch{1}.spm.stats.factorial_design.globalm.glonorm = 1;

    % Estimate
    matlabbatch{2}.spm.stats.fmri_est.spmmat(1) = cfg_dep('Factorial design specification: SPM.mat File', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));
    matlabbatch{2}.spm.stats.fmri_est.write_residuals = 0;
    matlabbatch{2}.spm.stats.fmri_est.method.Classical = 1;

    % Contrast Manager
    matlabbatch{3}.spm.stats.con.spmmat(1) = cfg_dep('Model estimation: SPM.mat File', substruct('.','val', '{}',{2}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));   

    matlabbatch{3}.spm.stats.con.consess{1}.tcon.name = [curr_con_name '_positive'];
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.weights = [1 -1];
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.sessrep = 'none';

    matlabbatch{3}.spm.stats.con.consess{2}.tcon.name = [curr_con_name '_negative'];
    matlabbatch{3}.spm.stats.con.consess{2}.tcon.weights = [-1 1];
    matlabbatch{3}.spm.stats.con.consess{2}.tcon.sessrep = 'none';
    
    matlabbatch{3}.spm.stats.con.delete = 1;

    % Results Report
    matlabbatch{4}.spm.stats.results.spmmat(1) = cfg_dep('Contrast Manager: SPM.mat File', substruct('.','val', '{}',{3}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));
    matlabbatch{4}.spm.stats.results.conspec.titlestr = '';
    matlabbatch{4}.spm.stats.results.conspec.contrasts = Inf;
    matlabbatch{4}.spm.stats.results.conspec.threshdesc = 'none';
    matlabbatch{4}.spm.stats.results.conspec.thresh = 0.001;
    matlabbatch{4}.spm.stats.results.conspec.extent = 10;
    matlabbatch{4}.spm.stats.results.conspec.conjunction = 1;
    matlabbatch{4}.spm.stats.results.conspec.mask.none = 1;
    matlabbatch{4}.spm.stats.results.units = 1;
    matlabbatch{4}.spm.stats.results.export = cell(1, 0);

    % RUN THE BATCH
    spm_jobman('run',matlabbatch);
    
end