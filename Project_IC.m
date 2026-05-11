%% Project - Image Coding

clc
clear
close all


%% Load an image and segment it into blocks

file = 'dog_photo.jpeg';
block_size = 8;

display_block=1; % 1 for display random block, 0 for no.

% Open image
img = imread(file);

% Display original image
figure(1);
imshow(img, 'InitialMagnification', 'fit');
title('Original Image');

% Get image dimensions
[rows, cols, channels] = size(img);

% Calculate number of blocks needed
num_blocks_row = ceil(rows / block_size);
num_blocks_col = ceil(cols / block_size);


% Calculate padded dimensions
padded_rows = num_blocks_row * block_size;
padded_cols = num_blocks_col * block_size;

% Manual padding
img_padded = zeros(padded_rows, padded_cols, channels);
img_padded(1:rows, 1:cols, :) = img;


% Initialize cell array to store blocks
blocks = cell(num_blocks_row, num_blocks_col, channels);

% Extract blocks
for ch = 1:channels
    for i = 1:num_blocks_row
        for j = 1:num_blocks_col
            rows = (i-1)*block_size + (1:block_size);
            cols = (j-1)*block_size + (1:block_size);
            blocks{i, j, ch} = img_padded(rows, cols, ch);
        end
    end
end

% Display a random block to verify segmentation
if display_block == 1
    figure(2);
    subplot(3, 2, 1);

    random_i = randi(num_blocks_row);
    random_j = randi(num_blocks_col);

    % For color images, combine all 3 channels
    random_block = cat(3, blocks{random_i, random_j, 1}, ...
                           blocks{random_i, random_j, 2}, ...
                           blocks{random_i, random_j, 3});
    imshow(uint8(random_block), 'InitialMagnification', 'fit');
    
    
    title(sprintf('Random Block at position (%d, %d)', random_i, random_j));
    
    % Print block information
    fprintf('Displaying random block at position (%d, %d)\n', random_i, random_j);
    fprintf('Block size: %d x %d\n', size(blocks{random_i, random_j, 1}, 1), size(blocks{random_i, random_j, 1}, 2));
end

%% Apply the DCT to each block


dct_blocks = cell(num_blocks_row, num_blocks_col, channels);

for ch = 1:channels
    for i = 1:num_blocks_row
        for j = 1:num_blocks_col
            % Apply 2D DCT to each 8x8 block
            dct_blocks{i, j, ch} = dct2(blocks{i, j, ch});
        end
    end
end

if display_block == 1
    figure(2);
    subplot(3, 2, 2);
    
    % For color images, combine all 3 channels
    random_dct_block = cat(3, dct_blocks{random_i, random_j, 1}, ...
                           dct_blocks{random_i, random_j, 2}, ...
                           dct_blocks{random_i, random_j, 3});
    imshow(uint8(random_dct_block), 'InitialMagnification', 'fit');
    
    
    title(sprintf('Random DCT Block'));
    
    % Print block information
    fprintf('Displaying random DCT block');
end

%% Quantise or zero out coefficients

% ====================== Simple thresholding Method - zero out small coefficients ====================== %
threshold = 50; % Adjust this value to control compression

quantized_blocks_thresh = cell(num_blocks_row, num_blocks_col, channels);

for ch = 1:channels
    for i = 1:num_blocks_row
        for j = 1:num_blocks_col
            
            % Zero out coefficients below threshold
            quantized_block = dct_blocks{i, j, ch};
            quantized_block(abs(dct_blocks{i, j, ch}) < threshold) = 0;
            
            quantized_blocks_thresh{i, j, ch} = quantized_block;
        end
    end
end

if display_block == 1
    figure(2);
    subplot(3, 2, 3);
    
    % For color images, combine all 3 channels
    random_quantized_blocks_thresh = cat(3, quantized_blocks_thresh{random_i, random_j, 1}, ...
                           quantized_blocks_thresh{random_i, random_j, 2}, ...
                           quantized_blocks_thresh{random_i, random_j, 3});
    imshow(uint8(random_quantized_blocks_thresh), 'InitialMagnification', 'fit'); 
    title(sprintf('Random Threshold Block with threshold %d\n', threshold));
    
    % Print block information
    fprintf('Displaying random DCT block with threshold %d\n', threshold);
end


% ====================== Keep only low-frequency coefficients (top-left portion) ====================== %
keep_size = 3; % Keep only top-left 4x4 coefficients

quantized_blocks_lowpass = cell(num_blocks_row, num_blocks_col, channels);

for ch = 1:channels
    for i = 1:num_blocks_row
        for j = 1:num_blocks_col
            dct_block = dct_blocks{i, j, ch};
            
            % Create quantized block with zeros
            quantized_block = zeros(size(dct_block));
            
            % Keep only top-left coefficients
            quantized_block(1:keep_size, 1:keep_size) = dct_block(1:keep_size, 1:keep_size);
            
            quantized_blocks_lowpass{i, j, ch} = quantized_block;
        end
    end
end

if display_block == 1
    figure(2);
    subplot(3, 2, 4);
    
    % For color images, combine all 3 channels
    random_quantized_blocks_lowpass = cat(3, quantized_blocks_lowpass{random_i, random_j, 1}, ...
                           quantized_blocks_lowpass{random_i, random_j, 2}, ...
                           quantized_blocks_lowpass{random_i, random_j, 3});
    imshow(uint8(random_quantized_blocks_lowpass), 'InitialMagnification', 'fit'); 
    title(sprintf('Random block with lowpass keep size %d\n', keep_size));
    
    % Print block
    fprintf('Displaying random block with lowpass keep size %d\n', keep_size);
end

fprintf('Low-pass filtering: keeping only %dx%d coefficients\n', keep_size, keep_size);


% ====================== Simple thresholding Method - zero out small coefficients ====================== %
if block_size == 8 % can only do this for 8x8 bloxk size

    % JPEG-style quantization matrix (8x8)
    Q = [16 11 10 16 24 40 51 61;
         12 12 14 19 26 58 60 55;
         14 13 16 24 40 57 69 56;
         14 17 22 29 51 87 80 62;
         18 22 37 56 68 109 103 77;
         24 35 55 64 81 104 113 92;
         49 64 78 87 103 121 120 101;
         72 92 95 98 112 100 103 99];
    
    % Scale quantization matrix for different quality levels
    quality_factor = 10; % 1-100 (higher = better quality, less compression)
    if quality_factor < 50
        scale = 5000 / quality_factor;
    else
        scale = 200 - 2 * quality_factor;
    end
    Q_scaled = round(Q * scale / 100);
    Q_scaled(Q_scaled < 1) = 1; % Prevent division by zero
    
    quantized_blocks_jpeg = cell(num_blocks_row, num_blocks_col, channels);
    
    for ch = 1:channels
        for i = 1:num_blocks_row
            for j = 1:num_blocks_col
                dct_block = dct_blocks{i, j, ch};
                
                % JPEG quantization: divide by Q matrix and round
                quantized_block = round(dct_block ./ Q_scaled);
                
                quantized_blocks_jpeg{i, j, ch} = quantized_block;
            end
        end
    end
    
    

    if display_block == 1
        figure(2);
        subplot(3, 2, 5);
        
        % For color images, combine all 3 channels
        random_quantized_blocks_jpeg= cat(3, quantized_blocks_jpeg{random_i, random_j, 1}, ...
                               quantized_blocks_jpeg{random_i, random_j, 2}, ...
                               quantized_blocks_jpeg{random_i, random_j, 3});
        imshow(uint8(random_quantized_blocks_jpeg), 'InitialMagnification', 'fit'); 
        title(sprintf('Random block with jpeg quantisation qulaity %d\n', quality_factor));
        
        % Print block
        fprintf('JPEG-style quantization applied with quality factor = %d\n', quality_factor);
    end

end


%% Reconstruct the Image

% choose compressed blocks to reconstruct
%compressed_blocks = quantized_blocks_thresh;
%compressed_blocks = quantized_blocks_lowpass;
compressed_blocks = quantized_blocks_jpeg;

% Create storage for reconstructed blocks
reconstructed_blocks = cell(num_blocks_row, num_blocks_col, channels);

for ch = 1:channels
    for i = 1:num_blocks_row
        for j = 1:num_blocks_col

            block = compressed_blocks{i,j,ch};

            % If using JPEG quantization, undo quantization first
            if exist('Q_scaled', 'var') && isequal(compressed_blocks, quantized_blocks_jpeg)
                block = block .* Q_scaled;
            end

            % Apply inverse DCT
            reconstructed_blocks{i,j,ch} = idct2(block);

        end
    end
end


%% Combine Blocks Back Into Full Image

reconstructed_img = zeros(padded_rows, padded_cols, channels);

for ch = 1:channels
    for i = 1:num_blocks_row
        for j = 1:num_blocks_col

            row_idx = (i-1)*block_size + (1:block_size);
            col_idx = (j-1)*block_size + (1:block_size);

            reconstructed_img(row_idx, col_idx, ch) = ...
                reconstructed_blocks{i,j,ch};

        end
    end
end

%%
% Recover original image dimensions
[original_rows, original_cols, ~] = size(img);

% Remove padding
reconstructed_img = reconstructed_img(1:original_rows, 1:original_cols, :);


%% Convert to Displayable Image

reconstructed_img = uint8(reconstructed_img);


%% Display Reconstructed Image

figure;
imshow(reconstructed_img, 'InitialMagnification', 'fit');
title('Reconstructed Image After IDCT');




% %% Measure distortion
% %% SSE vs Number of Coefficients Removed

block_sizes = [4 8 16];   % 4x4, 8x8, 16x16
keep_values = 1:8;

figure;

for b = 1:length(block_sizes)

    block_size = block_sizes(b);

    % Reload image
    img = imread(file);

    [rows, cols, channels] = size(img);

    % Number of blocks
    num_blocks_row = ceil(rows / block_size);
    num_blocks_col = ceil(cols / block_size);

    padded_rows = num_blocks_row * block_size;
    padded_cols = num_blocks_col * block_size;

    % Pad image
    img_padded = zeros(padded_rows, padded_cols, channels);
    img_padded(1:rows,1:cols,:) = img;

    sse_values = zeros(size(keep_values));

    for k = 1:length(keep_values)

        keep_size = keep_values(k);

        reconstructed_img = zeros(padded_rows, padded_cols, channels);

        for ch = 1:channels

            for i = 1:num_blocks_row

                for j = 1:num_blocks_col

                    row_idx = (i-1)*block_size + (1:block_size);
                    col_idx = (j-1)*block_size + (1:block_size);

                    block = img_padded(row_idx, col_idx, ch);

                    % DCT
                    D = dct2(block);

                    % Keep only low frequencies
                    D_filtered = zeros(size(D));

                    max_keep = min(keep_size, block_size);

                    D_filtered(1:max_keep,1:max_keep) = ...
                        D(1:max_keep,1:max_keep);

                    % IDCT
                    reconstructed_block = idct2(D_filtered);

                    reconstructed_img(row_idx,col_idx,ch) = ...
                        reconstructed_block;

                end
            end
        end

        % Remove padding
        reconstructed_crop = reconstructed_img(1:rows,1:cols,:);

        % SSE
        error = double(img) - reconstructed_crop;

        SSE = sum(error(:).^2);

        sse_values(k) = SSE;

    end

    subplot(1,3,b);

    coeffs_kept = keep_values.^2;
    coeffs_removed = block_size^2 - coeffs_kept;

    plot(coeffs_removed, sse_values, '-o');
    xlabel('Coefficients Removed Per Block');
    ylabel('SSE');
    title(sprintf('Block Size = %dx%d', block_size, block_size));
    grid on;

end
