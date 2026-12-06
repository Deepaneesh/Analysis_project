# Cleaning the Environment ==============================================================
%reset -sf
%whos     # Checking the Environment

# Set constants ==========================================================================

from scripts.constant import *

# Loading the functions in python 
from scripts.function import *

# Creating the projects folders ==========================================================

create_project_folders(dirs= ('input',
                               f'input/{edition}',
                               f'input/{edition}/Labour_force',
                               f'input/{edition}/employed',
                               f'input/{edition}/unemployed',
                               'output',
                               'scripts',
                               'plot'))

# Downloading the data from the world bank ==========================================

if download_data:
    from scripts.data_download import wb_data_download

    wb_data_download(start_year=start_year,
                     end_year=end_year,
                     edition=edition)

# Input data ===========================================================================

# Employed data
employed_data = pd.read_csv(get_latest_data(path = f'input/{edition}/employed'))

# UnEmployed data
unemployed_data = pd.read_csv(get_latest_data(path = f'input/{edition}/unemployed'))

# Labour force data
labour_force_data = pd.read_csv(get_latest_data(path = f'input/{edition}/Labour_force'))

# Pivoting longer

employed_data = employed_data.melt(id_vars= ['economy','Country'],
                   var_name='yr_year',
                   value_name= "employed_percent")

unemployed_data = unemployed_data.melt(id_vars = ['economy','Country'],
                     var_name= "yr_year",
                     value_name= "unemployed_percent" )

labour_force_data = labour_force_data.melt(id_vars= ['economy','Country'],
                                            var_name= "yr_year",
                                            value_name= "labour_force_count")

# Completing the years in every group =====================================================
# 1. for Employed data

groups = employed_data[['economy', 'Country']].drop_duplicates()

employed_data = (
    groups
    .merge(
        pd.DataFrame({'yr_year': yr_years}),
        how='cross'
    )
    .merge(
        employed_data,
        on=['economy', 'Country', 'yr_year'],
        how='left'
    )
)
# deleting the group
del groups

# 2. for Unemployed data

groups = unemployed_data[['economy', 'Country']].drop_duplicates()

unemployed_data = (
    groups
    .merge(
        pd.DataFrame({'yr_year': yr_years}),
        how='cross'
    )
    .merge(
        unemployed_data,
        on=['economy', 'Country', 'yr_year'],
        how='left'
    )
)
# deleting the group
del groups

# 3. for Labour force data

groups = labour_force_data[['economy', 'Country']].drop_duplicates()

labour_force_data = (
    groups
    .merge(
        pd.DataFrame({'yr_year': yr_years}),
        how='cross'
    )
    .merge(
        labour_force_data,
        on=['economy', 'Country', 'yr_year'],
        how='left'
    )
)
# deleting the group
del groups

# Merging th data

data_w= employed_data.\
             merge(unemployed_data,
                   how= 'outer',
                   on = ['economy','Country','yr_year']).\
             merge(labour_force_data,
                   how = 'outer',
                   on = ['economy','Country','yr_year'])

# Cleaning the Environment
del employed_data,unemployed_data,labour_force_data

# Converting the Year into numeric

data_w['year'] = data_w['yr_year'].str[2:].astype(int)

# Removing the yr_year

data_w.drop(columns = 'yr_year',inplace= True)

# Data Manipulation

data_w['others_percent'] = 100 - (data_w['employed_percent'] + data_w['unemployed_percent'])

data_w['employed_count'] = (data_w['employed_percent']*data_w['labour_force_count'])/100
data_w['unemployed_count'] = (data_w['unemployed_percent']*data_w['labour_force_count'])/100
data_w['others_count'] = (data_w['others_percent']*data_w['labour_force_count'])/100


# Forecasting

# 1. Selecting the countries which have more than 1 values for Employed percentage

available_country_for_empper = data_w.\
                      groupby('Country')['employed_percent'].\
                      count().\
                      sort_values().\
                      reset_index().\
                      rename(columns = {'employed_percent' : 'value'}).\
                      query('value >1')['Country'].to_list()


for i in available_country_for_empper:
    # printing the county name
    print(i)
    # Selecting the only the country index
    idx = data_w['Country'] == i
    # Selecting the country and ordering by years
    country_data = (
        data_w.loc[idx]
        .sort_values('year')
    )
    # Selecting only the employed_percentage column
    values = country_data['employed_percent'].to_numpy()
    print(values)
    # Applying my fill_spline funtion 
    data_w.loc[
        country_data.index,
        'f_employed_percent'
    ] = np.log(fill_spline(np.exp(values),back= True))
    print(np.log(fill_spline(np.exp(values),back= True)))
    
# Cleaning the Environment
del country_data, idx, i,available_country_for_empper,values

# 2. Selecting the countries which have more than 1 values for unemployed percentage

available_country_for_unempper = data_w.\
                      groupby('Country')['unemployed_percent'].\
                      count().\
                      sort_values().\
                      reset_index().\
                      rename(columns = {'unemployed_percent' : 'value'}).\
                      query('value >1')['Country'].to_list()


for i in available_country_for_unempper:
    # printing the county name
    print(i)
    # Selecting the only the country index
    idx = data_w['Country'] == i
    # Selecting the country and ordering by years
    country_data = (
        data_w.loc[idx]
        .sort_values('year')
    )
    # Selecting only the employed_percentage column
    values = country_data['unemployed_percent'].to_numpy()

    # Applying my fill_spline funtion 
    data_w.loc[
        country_data.index,
        'f_unemployed_percent'
    ] = np.log(fill_spline(np.exp(values),back= True))

# Cleaning the Environment
del country_data, idx, i,available_country_for_unempper, values

# 3. Selecting the countries which have more than 1 values for others percentage

available_country_for_othersper = data_w.\
                      groupby('Country')['others_percent'].\
                      count().\
                      sort_values().\
                      reset_index().\
                      rename(columns = {'others_percent' : 'value'}).\
                      query('value >1')['Country'].to_list()


for i in available_country_for_othersper:
    # printing the county name
    print(i)
    # Selecting the only the country index
    idx = data_w['Country'] == i
    # Selecting the country and ordering by years
    country_data = (
        data_w.loc[idx]
        .sort_values('year')
    )
    # Selecting only the employed_percentage column
    values = country_data['others_percent'].to_numpy()

    # Applying my fill_spline funtion 
    data_w.loc[
        country_data.index,
        'f_others_percent'
    ] = np.log(fill_spline(np.exp(values),back= True))

# Cleaning the Environment
del country_data, idx, i,available_country_for_othersper, values

# 2. Selecting the countries which have more than 1 values forlabours_force

available_country_for_lfc = data_w.\
                      groupby('Country')['labour_force_count'].\
                      count().\
                      sort_values().\
                      reset_index().\
                      rename(columns = {'labour_force_count' : 'value'}).\
                      query('value >1')['Country'].to_list()


for i in available_country_for_lfc:

    print(i)

    idx = data_w['Country'] == i

    country_data = (
        data_w.loc[idx]
        .sort_values('year')
    )

    values = country_data['labour_force_count'].to_numpy()

    print("values:")
    print(values)

    # Calculate growth rate
    gr_values = growth_rate(values)

    print("growth:")
    print(gr_values)

    # Fill / extrapolate growth rates
    pred_gr = np.log(
    fill_spline(
        np.exp(np.abs(gr_values)),
        back=True,
        method="pchip"
    )
)
    print("predicted growth:")
    print(pred_gr)

    # Apply growth rates to tails
    filled_values = apply_growth_rate_tail(
        x=values,
        growth_rate=pred_gr,
        left_tail=True,
        right_tail=True
    )

    print("final:")
    print(filled_values)

    data_w.loc[
        country_data.index,
        'f_labour_force_count'
    ] = filled_values

# Cleaning the Environment
del country_data, idx, i,available_country_for_lfc, values,gr_values,pred_gr, filled_values

# Adjusting the forcasted percentage before calculating the actual values.

data_w['f_tot_per'] =data_w['f_employed_percent']+data_w['f_unemployed_percent']+data_w['f_others_percent']

data_w['f_employed_percent'] = (data_w['f_employed_percent']/data_w['f_tot_per'])*100
data_w['f_unemployed_percent'] = (data_w['f_unemployed_percent']/data_w['f_tot_per'])*100
data_w['f_others_percent'] = (data_w['f_others_percent']/data_w['f_tot_per'])*100
data_w['f_tot_per'] =data_w['f_employed_percent']+data_w['f_unemployed_percent']+data_w['f_others_percent']

# Calculating the estimated values from estimated proportion
data_w['f_employed_count'] = (data_w['f_employed_percent']*data_w['f_labour_force_count'])/100
data_w['f_unemployed_count'] = (data_w['f_unemployed_percent']*data_w['f_labour_force_count'])/100
data_w['f_others_count'] = (data_w['f_others_percent']*data_w['f_labour_force_count'])/100



# Keeping only the updated data
keep_latest_files(path=f'input/{edition}/employed',n = 1)
keep_latest_files(path=f'input/{edition}/unemployed',n = 1)
keep_latest_files(path=f'input/{edition}/Labour_force',n = 1)


import numpy as np
import matplotlib.pyplot as plt
from matplotlib.backends.backend_pdf import PdfPages


output_pdf = "labour_force_country_plots.pdf"


with PdfPages(output_pdf) as pdf:

    for country in data_w["Country"].dropna().unique():

        country_data = (
            data_w
            .loc[data_w["Country"] == country]
            .sort_values("year")
            .copy()
        )

        # ============================================
        # Figure layout
        # ============================================

        fig = plt.figure(figsize=(14, 10))

        gs = fig.add_gridspec(
            2,
            2,
            height_ratios=[1, 1],
            hspace=0.35,
            wspace=0.25
        )

        fig.suptitle(
            country,
            fontsize=18,
            fontweight="bold"
        )

        # ============================================
        # Plot 1
        # ============================================

        ax1 = fig.add_subplot(gs[0, 0])

        # Employed
        ax1.plot(
            country_data["year"],
            country_data["f_employed_percent"],
            label="Employed",
            linewidth=1.5
        )

        ax1.plot(
            country_data["year"],
            country_data["employed_percent"],
            linestyle="none",
            marker="o",
            markersize=3
        )

        # Unemployed
        ax1.plot(
            country_data["year"],
            country_data["f_unemployed_percent"],
            label="Unemployed",
            linewidth=1.5
        )

        ax1.plot(
            country_data["year"],
            country_data["unemployed_percent"],
            linestyle="none",
            marker="o",
            markersize=3
        )

        # Others
        ax1.plot(
            country_data["year"],
            country_data["f_others_percent"],
            label="Others",
            linewidth=1.5
        )

        ax1.plot(
            country_data["year"],
            country_data["others_percent"],
            linestyle="none",
            marker="o",
            markersize=3
        )

        ax1.set_title(
            "Employment, Unemployment and Others (%)"
        )

        ax1.set_xlabel("Year")
        ax1.set_ylabel("Percentage (%)")

        ax1.grid(
            alpha=0.3
        )

        # ============================================
        # Plot 2
        # ============================================

        ax2 = fig.add_subplot(gs[0, 1])

        # Estimated = line
        ax2.plot(
            country_data["year"],
            country_data["f_labour_force_count"],
            label="Estimated",
            linewidth=1.5
        )

        # Actual = points
        ax2.plot(
            country_data["year"],
            country_data["labour_force_count"],
            linestyle="none",
            marker="o",
            markersize=3,
            label="Actual"
        )

        ax2.set_title(
            "Total Labour Force"
        )

        ax2.set_xlabel("Year")
        ax2.set_ylabel("Number of People")

        ax2.grid(
            alpha=0.3
        )

        # ============================================
        # Plot 3
        # ============================================

        ax3 = fig.add_subplot(gs[1, :])

        years = country_data["year"].to_numpy()

        employed = (
            country_data["f_employed_count"]
            .fillna(0)
            .to_numpy()
        )

        unemployed = (
            country_data["f_unemployed_count"]
            .fillna(0)
            .to_numpy()
        )

        others = (
            country_data["f_others_count"]
            .fillna(0)
            .to_numpy()
        )

        # Employed
        ax3.bar(
            years,
            employed,
            label="Estimated Employed"
        )

        # Unemployed
        ax3.bar(
            years,
            unemployed,
            bottom=employed,
            label="Estimated Unemployed"
        )

        # Others
        ax3.bar(
            years,
            others,
            bottom=employed + unemployed,
            label="Estimated Others"
        )

        ax3.set_title(
            "Estimated Labour-Force Status"
        )

        ax3.set_xlabel("Year")
        ax3.set_ylabel("Number of People")

        ax3.grid(
            axis="y",
            alpha=0.3
        )

        # ============================================
        # Common Legend
        # ============================================

        handles1, labels1 = (
            ax1.get_legend_handles_labels()
        )

        handles2, labels2 = (
            ax2.get_legend_handles_labels()
        )

        handles3, labels3 = (
            ax3.get_legend_handles_labels()
        )

        handles = (
            handles1
            + handles2
            + handles3
        )

        labels = (
            labels1
            + labels2
            + labels3
        )

        # Remove duplicate labels
        unique = dict(
            zip(labels, handles)
        )

        fig.legend(
            unique.values(),
            unique.keys(),
            loc="lower center",
            ncol=4,
            bbox_to_anchor=(0.5, 0.01)
        )

        # Space for legend
        fig.subplots_adjust(
            top=0.92,
            bottom=0.10
        )

        # Save one country = one page
        pdf.savefig(
            fig,
            bbox_inches="tight"
        )

        plt.close(fig)


print(
    f"PDF created successfully: {output_pdf}"
)
