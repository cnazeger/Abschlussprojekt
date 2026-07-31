%%
clear all
close all

%% Add SPM
spm_path = 'F:\Dropbox\Public\fMRI_Datasets\spm25\spm';
addpath(spm_path)
spm fmri

%% Setup
first_level_dir_group1 = '/data/pt_01902/Data/fMRI_Course/ds000117_Dropbox/derivatives/first_level/old_group';
subj_dirs_group1 = dir([first_level_dir_group1 '/sub-*']);

first_level_dir_group2 = '/data/pt_01902/Data/fMRI_Course/ds000117_Dropbox/derivatives/first_level/young_group';
subj_dirs_group2 = dir([first_level_dir_group2 '/sub-*']);

con_images = {'con_0001.nii';'con_0002.nii';'con_0003.nii';
              'con_0004.nii';'con_0005.nii';'con_0006.nii'};
          
con_names = {'FAMOUS_VS_UNFAMILIAR';'FACES_VS_SCRAMBLED';'FAMOUS_VS_SCRAMBLED';
             'UNFAMILIAR_VS_SCRAMBLED';'SCRAMBLED_VS_REST';'FACES_VS_REST'};
         
second_level_dir = '/data/pt_01902/Data/fMRI_Course/ds000117_Dropbox/derivatives/second_level/two_sampleT';

GM_mask_path = ''; % optional: add path of gray matter mask (e.g. gray_matter_mask_bin.nii from Moodle)

%%
for iCon = 1:numel(con_images)         

    curr_con_image = con_images{iCon}
    curr_con_name = con_names{iCon}
    
    curr_outdir = [second_level_dir '/' curr_con_name]
    mkdir(curr_outdir)
    
    %% For the current contrast, get the con-images for each subject
    con_struct_group1 = cell(numel(subj_dirs_group1),1);
    
    for iSubject = 1:numel(subj_dirs_group1)
        
        curr_subj = subj_dirs_group1(iSubject);
        curr_subj_path = [curr_subj.folder '/' curr_subj.name];
        
        % get con-image for current subject
        subj_con_image = dir([curr_subj_path '/' curr_con_image]);
        
        if numel(subj_con_image) ~= 1
            error('Could not find exactly 1 con-image for current subject!')
        end
        
        subj_con_image_path = [subj_con_image.folder '/' subj_con_image.name];
        
        con_struct_group1(iSubject) = {subj_con_image_path};
    end
    
    %%
    con_struct_group2 = cell(numel(subj_dirs_group2),1);
    for iSubject = 1:numel(subj_dirs_group2)
        
        curr_subj = subj_dirs_group2(iSubject);
        curr_subj_path = [curr_subj.folder '/' curr_subj.name];
        
        % get con-image for current subject
        subj_con_image = dir([curr_subj_path '/' curr_con_image]);
        
        if numel(subj_con_image) ~= 1
            error('Could not find exactly 1 con-image for current subject!')
        end
        
        subj_con_image_path = [subj_con_image.folder '/' subj_con_image.name];
        
        con_struct_group2(iSubject) = {subj_con_image_path};
    end
    
    %% Define the rest of the batch
    clear matlabbatch
    
    % Specify second-level design
    matlabbatch{1}.spm.stats.factorial_design.dir = {curr_outdir};
    matlabbatch{1}.spm.stats.factorial_design.des.t2.scans1 = con_struct_group1;
    matlabbatch{1}.spm.stats.factorial_design.des.t2.scans2 = con_struct_group2;
    matlabbatch{1}.spm.stats.factorial_design.des.t2.dept = 0;
    matlabbatch{1}.spm.stats.factorial_design.des.t2.variance = 1;
    matlabbatch{1}.spm.stats.factorial_design.des.t2.gmsca = 0;
    matlabbatch{1}.spm.stats.factorial_design.des.t2.ancova = 0;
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
    
    % Contrasts Manager
    matlabbatch{3}.spm.stats.con.spmmat(1) = cfg_dep('Model estimation: SPM.mat File', substruct('.','val', '{}',{2}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));
    
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.name = ['Group_1_>_2_for_' curr_con_name];
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.weights = [1 -1];
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.sessrep = 'none';

    matlabbatch{3}.spm.stats.con.consess{2}.tcon.name = ['Group_2_>_1_for_' curr_con_name];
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
    
    %%% Run the batch
    spm_jobman('run',matlabbatch)
    
end